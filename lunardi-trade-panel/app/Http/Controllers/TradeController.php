<?php

namespace App\Http\Controllers;

use App\Models\Trade;
use Illuminate\Http\Request;
use Carbon\Carbon;
use Illuminate\Database\QueryException;

class TradeController extends Controller
{
    public function index(Request $request)
    {
        try {
            $query = Trade::query();
            
            // Filtros
            if ($request->filled('date_from')) {
                $query->whereDate('opened_at', '>=', $request->date_from);
            }
            
            if ($request->filled('date_to')) {
                $query->whereDate('opened_at', '<=', $request->date_to);
            }
            
            if ($request->filled('symbol')) {
                $query->where('symbol', $request->symbol);
            }
            
            if ($request->filled('direction')) {
                $query->where('direction', $request->direction);
            }
            
            if ($request->filled('volume_signal')) {
                $query->where('volume_signal', $request->volume_signal);
            }
            
            $trades = $query->orderBy('opened_at', 'desc')->paginate(25);
        } catch (QueryException $e) {
            // Se a tabela não existir, retornar paginação vazia
            $trades = new \Illuminate\Pagination\LengthAwarePaginator(
                collect([]),
                0,
                25,
                1
            );
        }
        
        return view('trades.index', compact('trades'));
    }

    public function show(Trade $trade)
    {
        return view('trades.show', compact('trade'));
    }
}
