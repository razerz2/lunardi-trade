<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SymbolRobotStatus extends Model
{
    protected $table = 'symbol_robot_status';

    protected $fillable = [
        'symbol', 'current_stage', 'message',
        'last_poi', 'last_volume_signal',
        'last_choch', 'last_ob', 'last_error'
    ];

    protected $casts = [
        'last_poi' => 'array',
        'last_choch' => 'array',
        'last_ob' => 'array',
    ];
}
