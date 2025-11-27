<?php

namespace App\Http\Controllers;

use App\Models\LogEntry;
use Illuminate\Database\QueryException;

class LogController extends Controller
{
    public function index()
    {
        try {
            $logs = LogEntry::orderBy('created_at', 'desc')->paginate(50);
        } catch (QueryException $e) {
            // Se a tabela não existir, retornar paginação vazia
            $logs = new \Illuminate\Pagination\LengthAwarePaginator(
                collect([]),
                0,
                50,
                1
            );
        }
        
        return view('logs.index', compact('logs'));
    }
}
