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
            
            return redirect()->back()->with('status', 'Pedido de sincronização de ativos enviado. O EA processará em breve.');
        } catch (\Exception $e) {
            return redirect()->back()->withErrors([
                'error' => 'Erro ao enviar pedido de sincronização: ' . $e->getMessage()
            ]);
        }
    }
}
