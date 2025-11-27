<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class RobotStatus extends Model
{
    protected $table = 'robot_status';

    protected $fillable = [
        'current_stage',
        'message',
        'last_poi',
        'last_volume_signal',
        'last_choch',
        'last_ob',
        'last_error',
    ];

    protected $casts = [
        'last_poi' => 'array',
        'last_choch' => 'array',
        'last_ob' => 'array',
    ];

    public static function getStatus()
    {
        return self::find(1) ?? self::firstOrCreate(['id' => 1], [
            'current_stage' => 'idle',
            'message' => 'Aguardando primeiros dados do EA',
        ]);
    }
}
