<?php

namespace App\Http\Controllers;

use App\Models\SymbolControlFlag;
use Illuminate\Http\Request;
use Illuminate\Database\QueryException;

class SymbolControlController extends Controller
{
    public function update($symbol, Request $request)
    {
        $request->validate([
            'status' => 'required|in:start,stop,restart'
        ]);

        try {
            SymbolControlFlag::updateOrCreate(
                ['symbol' => $symbol],
                ['trading_status' => $request->status]
            );

            // Se for requisição AJAX, retornar JSON
            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => true,
                    'message' => "Status do símbolo {$symbol} atualizado para {$request->status}.",
                    'symbol' => $symbol,
                    'status' => $request->status
                ]);
            }

            return redirect()->back()->with('status', "Status do símbolo {$symbol} atualizado para {$request->status}.");
        } catch (QueryException $e) {
            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => false,
                    'error' => 'Erro ao atualizar status. Verifique se as migrações foram executadas.'
                ], 500);
            }

            return redirect()->back()->withErrors([
                'error' => 'Erro ao atualizar status. Verifique se as migrações foram executadas.'
            ]);
        }
    }

    public function start($symbol, Request $request)
    {
        try {
            $flag = SymbolControlFlag::where('symbol', $symbol)->first();

            // IMPEDIR EXECUÇÃO DUPLICADA
            if ($flag && strtolower(trim($flag->trading_status)) === 'start') {
                $message = "O robô para o ativo {$symbol} já está em execução.";
                
                if ($request->wantsJson() || $request->ajax()) {
                    return response()->json([
                        'success' => false,
                        'error' => $message
                    ], 400);
                }

                return redirect()->back()->with('error', $message);
            }

            // Criar ou atualizar flag
            SymbolControlFlag::updateOrCreate(
                ['symbol' => $symbol],
                ['trading_status' => 'start']
            );

            $message = "Robô ativado para o ativo {$symbol}.";

            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => true,
                    'message' => $message,
                    'symbol' => $symbol
                ]);
            }

            return redirect()->back()->with('success', $message);
        } catch (QueryException $e) {
            $error = 'Erro ao ativar robô. Verifique se as migrações foram executadas.';
            
            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => false,
                    'error' => $error
                ], 500);
            }

            return redirect()->back()->withErrors(['error' => $error]);
        }
    }

    public function stop($symbol, Request $request)
    {
        try {
            SymbolControlFlag::updateOrCreate(
                ['symbol' => $symbol],
                ['trading_status' => 'stop']
            );

            $message = "Robô parado para o ativo {$symbol}.";

            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => true,
                    'message' => $message,
                    'symbol' => $symbol
                ]);
            }

            return redirect()->back()->with('success', $message);
        } catch (QueryException $e) {
            $error = 'Erro ao parar robô. Verifique se as migrações foram executadas.';
            
            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => false,
                    'error' => $error
                ], 500);
            }

            return redirect()->back()->withErrors(['error' => $error]);
        }
    }

    public function restart($symbol, Request $request)
    {
        try {
            SymbolControlFlag::updateOrCreate(
                ['symbol' => $symbol],
                ['trading_status' => 'restart']
            );

            $message = "Robô reiniciado para o ativo {$symbol}.";

            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => true,
                    'message' => $message,
                    'symbol' => $symbol
                ]);
            }

            return redirect()->back()->with('success', $message);
        } catch (QueryException $e) {
            $error = 'Erro ao reiniciar robô. Verifique se as migrações foram executadas.';
            
            if ($request->wantsJson() || $request->ajax()) {
                return response()->json([
                    'success' => false,
                    'error' => $error
                ], 500);
            }

            return redirect()->back()->withErrors(['error' => $error]);
        }
    }
}
