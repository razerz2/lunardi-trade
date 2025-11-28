<?php

namespace App\Http\Controllers;

use App\Models\TradingSymbol;
use App\Models\SystemFlag;
use Illuminate\Http\Request;

class RobotConfigController extends Controller
{
    public function index()
    {
        // Estatísticas de símbolos
        $totalSymbols = TradingSymbol::count();
        $lastSyncedAt = TradingSymbol::max('last_synced_at');
        $recentSymbols = TradingSymbol::orderBy('last_synced_at', 'desc')
            ->limit(10)
            ->get(['symbol', 'last_synced_at']);
        
        return view('robot.config.index', compact('totalSymbols', 'lastSyncedAt', 'recentSymbols'));
    }
    
    public function requestSyncSymbols(Request $request)
    {
        try {
            // Atualizar flag de resincronização
            SystemFlag::updateOrCreate(
                ['key' => 'request_symbols_resync'],
                [
                    'value' => now()->toDateTimeString(),
                    'updated_at' => now()
                ]
            );
            
            if ($request->expectsJson()) {
                return response()->json([
                    'success' => true,
                    'message' => 'Pedido de sincronização de ativos enviado. O EA processará em breve.'
                ]);
            }
            
            return redirect()->back()->with('status', 'Pedido de sincronização de ativos enviado. O EA processará em breve.');
        } catch (\Exception $e) {
            if ($request->expectsJson()) {
                return response()->json([
                    'success' => false,
                    'error' => 'Erro ao enviar pedido de sincronização: ' . $e->getMessage()
                ], 500);
            }
            
            return redirect()->back()->withErrors([
                'error' => 'Erro ao enviar pedido de sincronização: ' . $e->getMessage()
            ]);
        }
    }
    
    public function getSyncStatus(Request $request)
    {
        try {
            $totalSymbols = TradingSymbol::count();
            $lastSyncedAt = TradingSymbol::max('last_synced_at');
            $recentSymbolsCount = TradingSymbol::whereNotNull('last_synced_at')
                ->where('last_synced_at', '>=', now()->subMinutes(5))
                ->count();
            
            // Verificar se há pedido pendente
            $syncRequest = SystemFlag::where('key', 'request_symbols_resync')->first();
            $lastSyncProcessed = SystemFlag::where('key', 'symbols_resynced_at')->first();
            
            $hasPendingRequest = false;
            if ($syncRequest && $lastSyncProcessed) {
                $requestTime = \Carbon\Carbon::parse($syncRequest->value);
                $processedTime = \Carbon\Carbon::parse($lastSyncProcessed->value);
                $hasPendingRequest = $requestTime->greaterThan($processedTime);
            } elseif ($syncRequest) {
                $hasPendingRequest = true;
            }
            
            return response()->json([
                'total_symbols' => $totalSymbols,
                'last_synced_at' => $lastSyncedAt ? $lastSyncedAt->toDateTimeString() : null,
                'recent_synced_count' => $recentSymbolsCount,
                'has_pending_request' => $hasPendingRequest,
                'sync_request_time' => $syncRequest ? $syncRequest->value : null,
                'last_processed_time' => $lastSyncProcessed ? $lastSyncProcessed->value : null,
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'error' => 'Erro ao obter status da sincronização: ' . $e->getMessage()
            ], 500);
        }
    }
}
