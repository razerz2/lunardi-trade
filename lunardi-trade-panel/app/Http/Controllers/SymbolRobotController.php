<?php

namespace App\Http\Controllers;

use App\Models\SymbolRobotStatus;
use App\Models\SymbolControlFlag;
use App\Models\SymbolStatusHistory;
use App\Models\TradingSymbol;
use Illuminate\Http\Request;
use Illuminate\Database\QueryException;

class SymbolRobotController extends Controller
{
    public function index(Request $request)
    {
        try {
            // Buscar TODOS os símbolos sincronizados do MetaTrader (trading_symbols)
            // Não filtrar por is_visible_in_dashboard - mostrar todos os sincronizados
            $tradingSymbols = TradingSymbol::orderBy('symbol')->get();
            
            // Se não houver trading_symbols, usar symbol_control_flags como fallback
            if ($tradingSymbols->isEmpty()) {
                $controlFlags = SymbolControlFlag::orderBy('symbol')->get();
                $tradingSymbols = $controlFlags->map(function ($flag) {
                    $ts = new TradingSymbol();
                    $ts->symbol = $flag->symbol;
                    $ts->is_enabled = true;
                    $ts->is_visible_in_dashboard = true;
                    $ts->last_synced_at = null;
                    return $ts;
                });
            }
            
            // Buscar todos os status existentes
            $statuses = SymbolRobotStatus::orderBy('symbol')->get()->keyBy('symbol');
            
            // Buscar todos os controles
            $controls = SymbolControlFlag::orderBy('symbol')->get()->keyBy('symbol');
            
            // Combinar dados
            $symbols = $tradingSymbols->map(function ($tradingSymbol) use ($statuses, $controls) {
                $symbol = $tradingSymbol->symbol;
                
                $status = $statuses->get($symbol);
                if (!$status) {
                    $status = new SymbolRobotStatus();
                    $status->symbol = $symbol;
                    $status->current_stage = 'idle';
                    $status->message = 'Aguardando dados do EA';
                }
                
                $control = $controls->get($symbol);
                if (!$control) {
                    $control = new SymbolControlFlag();
                    $control->symbol = $symbol;
                    $control->trading_status = 'stop';
                }
                
                // Adicionar controle ao status
                $status->trading_status = $control->trading_status;
                $status->is_enabled = $tradingSymbol->is_enabled;
                $status->last_synced_at = $tradingSymbol->last_synced_at;
                $status->description = $tradingSymbol->description;
                
                return $status;
            });
            
            // Se for requisição JSON, retornar apenas os dados
            if ($request->wantsJson() || $request->has('json')) {
                return response()->json($symbols->values());
            }
            
            return view('robot.symbols', compact('symbols'));
        } catch (QueryException $e) {
            // Se a tabela não existir, retornar array vazio
            if ($request->wantsJson() || $request->has('json')) {
                return response()->json([]);
            }
            
            return view('robot.symbols', ['symbols' => collect([])]);
        }
    }

    public function show($symbol)
    {
        try {
            // Verificar se o símbolo existe em trading_symbols (sincronizado do MT5)
            $tradingSymbol = TradingSymbol::where('symbol', $symbol)->first();
            
            if (!$tradingSymbol) {
                // Se não estiver em trading_symbols, verificar se está em symbol_control_flags
                $controlFlag = SymbolControlFlag::where('symbol', $symbol)->first();
                if (!$controlFlag) {
                    abort(404, 'Símbolo não encontrado. Este ativo não foi sincronizado do MetaTrader.');
                }
            }
            
            // Buscar controle (pode não existir ainda)
            if (!isset($controlFlag)) {
                $controlFlag = SymbolControlFlag::where('symbol', $symbol)->first();
            }
            
            // Buscar ou criar status
            $status = SymbolRobotStatus::where('symbol', $symbol)->first();
            
            if (!$status) {
                // Criar status vazio se não existir
                $status = new SymbolRobotStatus();
                $status->symbol = $symbol;
                $status->current_stage = 'idle';
                $status->message = 'Aguardando dados do EA';
            }
            
            // Buscar histórico de etapas (últimos 100 registros)
            // Tratar exceção caso a tabela não exista
            try {
                $history = SymbolStatusHistory::where('symbol', $symbol)
                    ->orderBy('created_at', 'desc')
                    ->take(100)
                    ->get()
                    ->reverse(); // Reverter para ordem cronológica
            } catch (QueryException $e) {
                // Se a tabela não existir, retornar array vazio
                $history = collect([]);
            }
            
            // Buscar trades relacionados a este símbolo
            try {
                $trades = \App\Models\Trade::where('symbol', $symbol)
                    ->orderBy('opened_at', 'desc')
                    ->take(20)
                    ->get();
            } catch (QueryException $e) {
                $trades = collect([]);
            }
            
            // Mapeamento de stages para valores numéricos para o gráfico
            $stageMap = [
                'idle'             => 0,
                'scanning_htf'     => 1,
                'in_poi'           => 2,
                'checking_volume'  => 3,
                'volume_ok'        => 4,
                'awaiting_choch'   => 5,
                'awaiting_retest'  => 6,
                'entry_triggered'  => 7,
                'entry_blocked'    => 8,
                'entry_error'      => 9,
                'trade_management' => 10,
                'error'            => -1,
                // Stages legados (mantidos para compatibilidade)
                'waiting_choch'    => 5,
                'choch_detected'   => 6,
                'waiting_retest'   => 6,
            ];
            
            return view('robot.symbol', compact('status', 'history', 'stageMap', 'tradingSymbol', 'controlFlag', 'trades'));
        } catch (QueryException $e) {
            // Se houver erro de tabela não encontrada, retornar erro 500 com mensagem amigável
            abort(500, 'Erro ao acessar o banco de dados. Verifique se as migrações foram executadas.');
        }
    }
}
