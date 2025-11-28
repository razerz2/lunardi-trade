<?php

use App\Http\Controllers\ProfileController;
use App\Http\Controllers\DashboardController;
use App\Http\Controllers\TradeController;
use App\Http\Controllers\LogController;
use App\Http\Controllers\RobotController;
use App\Http\Controllers\SymbolRobotController;
use App\Http\Controllers\SymbolControlController;
use App\Http\Controllers\RobotConfigController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/dashboard', [DashboardController::class, 'index'])
    ->middleware(['auth', 'verified'])
    ->name('dashboard');

Route::middleware('auth')->group(function () {
    Route::get('/profile', [ProfileController::class, 'edit'])->name('profile.edit');
    Route::patch('/profile', [ProfileController::class, 'update'])->name('profile.update');
    Route::delete('/profile', [ProfileController::class, 'destroy'])->name('profile.destroy');
    
    // Rotas de trades
    Route::get('/trades', [TradeController::class, 'index'])->name('trades.index');
    Route::get('/trades/{trade}', [TradeController::class, 'show'])->name('trades.show');
    
    // Rotas de logs
    Route::get('/logs', [LogController::class, 'index'])->name('logs.index');
    
    // Rotas do robô
    Route::get('/robot', [RobotController::class, 'index'])->name('robot.index');
    Route::get('/robot/control', [RobotController::class, 'control'])->name('robot.control.index');
    Route::post('/robot/start', [RobotController::class, 'start'])->name('robot.start');
    Route::post('/robot/stop', [RobotController::class, 'stop'])->name('robot.stop');
    Route::post('/robot/restart', [RobotController::class, 'restart'])->name('robot.restart');
    
    Route::get('/robot/status', [App\Http\Controllers\RobotStatusController::class, 'index'])
        ->name('robot.status');
    
    Route::get('/robot/status/json', function () {
        try {
            $status = \App\Models\RobotStatus::find(1);
            
            if (!$status) {
                $status = \App\Models\RobotStatus::getStatus();
            }
            
            return response()->json($status);
        } catch (\Exception $e) {
            return response()->json([
                'error' => 'Erro ao carregar status do robô',
                'message' => $e->getMessage()
            ], 500);
        }
    })->name('robot.status.json');
    
    // Rotas de controle por símbolo
    Route::get('/robot/symbols', [SymbolRobotController::class, 'index'])
        ->name('robot.symbols');
    
    Route::get('/robot/symbols/json', function () {
        try {
            // Buscar TODOS os símbolos sincronizados do MetaTrader (trading_symbols)
            $tradingSymbols = \App\Models\TradingSymbol::orderBy('symbol')->get();
            
            // Se não houver trading_symbols, usar symbol_control_flags como fallback
            if ($tradingSymbols->isEmpty()) {
                $controlFlags = \App\Models\SymbolControlFlag::orderBy('symbol')->get();
                $tradingSymbols = $controlFlags->map(function ($flag) {
                    $ts = new \App\Models\TradingSymbol();
                    $ts->symbol = $flag->symbol;
                    $ts->is_enabled = true;
                    $ts->is_visible_in_dashboard = true;
                    return $ts;
                });
            }
            
            // Buscar todos os status existentes
            $statuses = \App\Models\SymbolRobotStatus::orderBy('symbol')->get()->keyBy('symbol');
            
            // Buscar todos os controles
            $controls = \App\Models\SymbolControlFlag::orderBy('symbol')->get()->keyBy('symbol');
            
            // Combinar dados
            $symbols = $tradingSymbols->map(function ($tradingSymbol) use ($statuses, $controls) {
                $symbol = $tradingSymbol->symbol;
                
                $status = $statuses->get($symbol);
                if (!$status) {
                    $status = new \App\Models\SymbolRobotStatus();
                    $status->symbol = $symbol;
                    $status->current_stage = 'idle';
                    $status->message = 'Aguardando dados do EA';
                }
                
                $control = $controls->get($symbol);
                if (!$control) {
                    $control = new \App\Models\SymbolControlFlag();
                    $control->symbol = $symbol;
                    $control->trading_status = 'stop';
                }
                
                // Adicionar controle ao status
                $status->trading_status = strtolower($control->trading_status);
                $status->is_enabled = $tradingSymbol->is_enabled;
                $status->last_synced_at = $tradingSymbol->last_synced_at;
                
                return $status;
            });
            
            return response()->json($symbols->values());
        } catch (\Illuminate\Database\QueryException $e) {
            // Se a tabela não existir, retornar array vazio
            return response()->json([]);
        } catch (\Exception $e) {
            return response()->json([
                'error' => 'Erro ao carregar símbolos',
                'message' => $e->getMessage()
            ], 500);
        }
    })->name('robot.symbols.json');
    
    Route::get('/robot/symbol/{symbol}', [SymbolRobotController::class, 'show'])
        ->name('robot.symbol');
    
    Route::get('/robot/symbol/{symbol}/json', function($symbol) {
        try {
            // Verificar se o símbolo existe em symbol_control_flags
            $controlFlag = \App\Models\SymbolControlFlag::where('symbol', $symbol)->first();
            
            if (!$controlFlag) {
                return response()->json([
                    'error' => 'Símbolo não encontrado',
                    'symbol' => $symbol
                ], 404);
            }
            
            // Buscar status ou retornar objeto padrão
            $status = \App\Models\SymbolRobotStatus::where('symbol', $symbol)->first();
            
            if (!$status) {
                // Retornar objeto padrão se não houver status ainda
                return response()->json([
                    'symbol' => $symbol,
                    'current_stage' => 'idle',
                    'message' => 'Aguardando dados do EA',
                    'last_poi' => null,
                    'last_volume_signal' => null,
                    'last_choch' => null,
                    'last_ob' => null,
                    'last_error' => null,
                    'updated_at' => null
                ]);
            }
            
            return response()->json($status);
        } catch (\Exception $e) {
            return response()->json([
                'error' => 'Erro ao carregar status do símbolo',
                'message' => $e->getMessage()
            ], 500);
        }
    })->name('robot.symbol.json');
    
    Route::post('/robot/symbol/{symbol}/control', [SymbolControlController::class, 'update'])
        ->name('robot.symbol.control');
    
    // Rotas específicas para controle por símbolo
    Route::post('/robot/symbol/{symbol}/start', [SymbolControlController::class, 'start'])
        ->name('robot.symbol.start');
    Route::post('/robot/symbol/{symbol}/stop', [SymbolControlController::class, 'stop'])
        ->name('robot.symbol.stop');
    Route::post('/robot/symbol/{symbol}/restart', [SymbolControlController::class, 'restart'])
        ->name('robot.symbol.restart');
    
    // Endpoint JSON para status dos ativos em execução
    Route::get('/robot/control/status/json', function () {
        try {
            $symbols = collect([]);
            
            // Tentar primeiro com trading_symbols como base (se existir e tiver dados)
            $hasTradingSymbols = \App\Models\TradingSymbol::count() > 0;
            
            if ($hasTradingSymbols) {
                $symbols = \App\Models\TradingSymbol::query()
                    ->leftJoin('symbol_robot_status', 'trading_symbols.symbol', '=', 'symbol_robot_status.symbol')
                    ->leftJoin('symbol_control_flags', 'trading_symbols.symbol', '=', 'symbol_control_flags.symbol')
                    ->select([
                        'trading_symbols.symbol',
                        'symbol_robot_status.current_stage',
                        'symbol_robot_status.message',
                        'symbol_robot_status.last_volume_signal as volume',
                        'symbol_robot_status.updated_at',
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
                        return strtolower(trim($item->trading_status ?? '')) === 'start' || $item->current_stage !== null;
                    });
            }
            
            // Se não retornou nada, usar symbol_control_flags como base
            if ($symbols->isEmpty()) {
                $symbols = \App\Models\SymbolControlFlag::query()
                    ->leftJoin('symbol_robot_status', 'symbol_control_flags.symbol', '=', 'symbol_robot_status.symbol')
                    ->select([
                        'symbol_control_flags.symbol',
                        'symbol_robot_status.current_stage',
                        'symbol_robot_status.message',
                        'symbol_robot_status.last_volume_signal as volume',
                        'symbol_robot_status.updated_at',
                        'symbol_control_flags.trading_status',
                    ])
                    ->whereRaw('LOWER(symbol_control_flags.trading_status) = ?', ['start'])
                    ->orderBy('symbol_control_flags.symbol')
                    ->get();
            }
            
            return response()->json($symbols->map(function($item) {
                return [
                    'symbol' => $item->symbol,
                    'stage' => $item->current_stage ?? 'idle',
                    'trading_status' => strtolower($item->trading_status ?? 'stop'),
                    'updated_at' => $item->updated_at ? $item->updated_at->toDateTimeString() : null,
                    'volume' => $item->volume ?? 'none',
                    'message' => $item->message ?? 'Aguardando dados do EA'
                ];
            }));
        } catch (\Exception $e) {
            return response()->json([
                'error' => 'Erro ao carregar status',
                'message' => $e->getMessage()
            ], 500);
        }
    })->name('robot.control.status.json');
    
    // Rotas de configuração do robô
    Route::get('/robot/config', [RobotConfigController::class, 'index'])
        ->name('robot.config.index');
    Route::post('/robot/config/sync-symbols', [RobotConfigController::class, 'requestSyncSymbols'])
        ->name('robot.config.sync-symbols');
    Route::get('/robot/config/sync-status', [RobotConfigController::class, 'getSyncStatus'])
        ->name('robot.config.sync-status');
});

require __DIR__.'/auth.php';
