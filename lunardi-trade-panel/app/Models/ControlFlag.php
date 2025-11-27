<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ControlFlag extends Model
{
    public $timestamps = false;
    
    protected $fillable = [
        'trading_status',
        'updated_at',
    ];

    protected $casts = [
        'updated_at' => 'datetime',
    ];

    public static function getStatus(): string
    {
        $flag = self::find(1);
        return $flag ? $flag->trading_status : 'stop';
    }

    public static function setStatus(string $status): void
    {
        self::updateOrCreate(
            ['id' => 1],
            ['trading_status' => $status, 'updated_at' => now()]
        );
    }
}
