<?php

namespace App\Http\Controllers;

use App\Models\RobotStatus;
use Illuminate\Database\QueryException;

class RobotStatusController extends Controller
{
    public function index()
    {
        try {
            $status = RobotStatus::find(1);
            
            if (!$status) {
                $status = RobotStatus::getStatus();
            }
        } catch (QueryException $e) {
            // Se a tabela não existir, criar um status padrão
            $status = new RobotStatus();
            $status->status = 'unknown';
            $status->message = 'Aguardando dados do EA';
        }
        
        return view('robot.status', compact('status'));
    }
}
