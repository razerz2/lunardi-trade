<?php

namespace App\Http\Controllers;

use App\Models\ControlFlag;
use App\Models\TradingSymbol;
use App\Models\SymbolControlFlag;
use App\Models\SymbolRobotStatus;
use Illuminate\Database\QueryException;

class RobotController extends Controller
{
    public function index()
    {
        // Redirecionar para a nova página de controle
        return redirect()->route('robot.control.index');
    }

    public function start()
    {
        try {
            ControlFlag::setStatus('start');
            return back()->with('status', 'Robô iniciado com sucesso.');
        } catch (QueryException $e) {
            return back()->withErrors(['error' => 'Erro ao iniciar robô. Verifique se as migrações foram executadas.']);
        }
    }

    public function stop()
    {
        try {
            ControlFlag::setStatus('stop');
            return back()->with('status', 'Robô parado com sucesso.');
        } catch (QueryException $e) {
            return back()->withErrors(['error' => 'Erro ao parar robô. Verifique se as migrações foram executadas.']);
        }
    }

    public function restart()
    {
        try {
            ControlFlag::setStatus('restart');
            return back()->with('status', 'Robô reiniciado com sucesso.');
        } catch (QueryException $e) {
            return back()->withErrors(['error' => 'Erro ao reiniciar robô. Verifique se as migrações foram executadas.']);
        }
    }

    public function control()
    {
        try {
            // Lista de ativos disponíveis para ativar
            // Se não houver trading_symbols, usar symbol_control_flags como fallback
            $availableSymbols = TradingSymbol::where('is_enabled', true)
                ->where('is_visible_in_dashboard', true)
                ->orderBy('symbol')
                ->pluck('symbol')
                ->toArray();
            
            // Se não houver símbolos em trading_symbols, buscar de symbol_control_flags
            if (empty($availableSymbols)) {
                $availableSymbols = SymbolControlFlag::orderBy('symbol')
                    ->pluck('symbol')
                    ->toArray();
            }

            // Lista de ativos já rodando (para impedir duplicação)
            $runningSymbols = SymbolControlFlag::whereRaw('LOWER(trading_status) = ?', ['start'])
                ->pluck('symbol')
                ->toArray();

            // Lista de ativos com dados completos (unindo as 3 tabelas)
            // Usar symbol_control_flags como base principal, pois é onde está o controle real
            // Se trading_symbols existir, fazer LEFT JOIN para pegar is_enabled
            $symbols = collect([]);
            
            try {
                // Tentar primeiro com trading_symbols como base (se existir e tiver dados)
                $hasTradingSymbols = TradingSymbol::count() > 0;
                
                if ($hasTradingSymbols) {
                    $symbols = TradingSymbol::query()
                        ->leftJoin('symbol_robot_status', 'trading_symbols.symbol', '=', 'symbol_robot_status.symbol')
                        ->leftJoin('symbol_control_flags', 'trading_symbols.symbol', '=', 'symbol_control_flags.symbol')
                        ->select([
                            'trading_symbols.symbol',
                            'trading_symbols.is_enabled',
                            'symbol_robot_status.current_stage',
                            'symbol_robot_status.message',
                            'symbol_robot_status.last_volume_signal',
                            'symbol_robot_status.updated_at as status_updated_at',
                            'symbol_control_flags.trading_status',
                        ])
                        ->where('trading_symbols.is_visible_in_dashboard', true)
                        ->where(function($query) {
                            $query->whereRaw('LOWER(symbol_control_flags.trading_status) = ?', ['start'])
                                  ->orWhereNotNull('symbol_robot_status.current_stage');
                        })
                        ->orderBy('trading_symbols.symbol')
                        ->get()
                        ->filter(function($item) {
                            // Filtrar apenas os que realmente estão rodando (status = start) ou têm dados
                            return strtolower(trim($item->trading_status ?? '')) === 'start' || $item->current_stage !== null;
                        });
                }
                
                // Se não retornou nada ou trading_symbols está vazia, usar symbol_control_flags como base
                if ($symbols->isEmpty()) {
                    $symbols = SymbolControlFlag::query()
                        ->leftJoin('symbol_robot_status', 'symbol_control_flags.symbol', '=', 'symbol_robot_status.symbol')
                        ->leftJoin('trading_symbols', 'symbol_control_flags.symbol', '=', 'trading_symbols.symbol')
                        ->select([
                            'symbol_control_flags.symbol',
                            'trading_symbols.is_enabled',
                            'symbol_robot_status.current_stage',
                            'symbol_robot_status.message',
                            'symbol_robot_status.last_volume_signal',
                            'symbol_robot_status.updated_at as status_updated_at',
                            'symbol_control_flags.trading_status',
                        ])
                        ->whereRaw('LOWER(symbol_control_flags.trading_status) = ?', ['start'])
                        ->orderBy('symbol_control_flags.symbol')
                        ->get();
                }
            } catch (\Exception $e) {
                // Se houver erro, usar symbol_control_flags como fallback
                $symbols = SymbolControlFlag::query()
                    ->leftJoin('symbol_robot_status', 'symbol_control_flags.symbol', '=', 'symbol_robot_status.symbol')
                    ->select([
                        'symbol_control_flags.symbol',
                        'symbol_robot_status.current_stage',
                        'symbol_robot_status.message',
                        'symbol_robot_status.last_volume_signal',
                        'symbol_robot_status.updated_at as status_updated_at',
                        'symbol_control_flags.trading_status',
                    ])
                    ->whereRaw('LOWER(symbol_control_flags.trading_status) = ?', ['start'])
                    ->orderBy('symbol_control_flags.symbol')
                    ->get();
            }

            return view('robot.control.index', compact('availableSymbols', 'symbols', 'runningSymbols'));
        } catch (QueryException $e) {
            return view('robot.control.index', [
                'availableSymbols' => [],
                'symbols' => collect([]),
                'runningSymbols' => []
            ])->withErrors(['error' => 'Erro ao carregar dados. Verifique se as migrações foram executadas.']);
        }
    }
}
