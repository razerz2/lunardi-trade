<?php

namespace App\Http\Controllers;

use App\Models\Trade;
use Carbon\Carbon;
use Illuminate\Database\QueryException;

class DashboardController extends Controller
{
    public function index()
    {
        try {
            $today = Carbon::today();
            
            // PnL Total
            $totalPnL = Trade::whereNotNull('profit')->sum('profit') ?? 0;
            
            // PnL do dia
            $todayPnL = Trade::whereDate('opened_at', $today)
                ->whereNotNull('profit')
                ->sum('profit') ?? 0;
            
            // Estatísticas de trades
            $totalTrades = Trade::count();
            $todayTrades = Trade::whereDate('opened_at', $today)->count();
            
            $closedTrades = Trade::whereNotNull('closed_at')->get();
            $winningTrades = $closedTrades->where('profit', '>', 0)->count();
            $winRate = $closedTrades->count() > 0 
                ? round(($winningTrades / $closedTrades->count()) * 100, 2) 
                : 0;
            
            // Últimos 30 dias de PnL - usando sintaxe compatível com SQLite
            $pnlByDay = Trade::selectRaw("date(opened_at) as date, SUM(profit) as total_profit")
                ->whereNotNull('profit')
                ->where('opened_at', '>=', Carbon::now()->subDays(30))
                ->groupBy('date')
                ->orderBy('date', 'asc')
                ->get();
            
            // Últimos trades
            $recentTrades = Trade::orderBy('opened_at', 'desc')->limit(10)->get();
        } catch (QueryException $e) {
            // Se a tabela não existir, retornar valores padrão
            $totalPnL = 0;
            $todayPnL = 0;
            $totalTrades = 0;
            $todayTrades = 0;
            $winRate = 0;
            $pnlByDay = collect([]);
            $recentTrades = collect([]);
        }
        
        return view('dashboard', compact(
            'totalPnL',
            'todayPnL',
            'totalTrades',
            'todayTrades',
            'winRate',
            'pnlByDay',
            'recentTrades'
        ));
    }
}
