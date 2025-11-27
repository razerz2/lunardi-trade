<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TradingSymbol extends Model
{
    protected $table = 'trading_symbols';

    protected $fillable = [
        'symbol',
        'description',
        'is_enabled',
        'is_visible_in_dashboard',
        'last_synced_at',
    ];

    protected $casts = [
        'is_enabled' => 'boolean',
        'is_visible_in_dashboard' => 'boolean',
        'last_synced_at' => 'datetime',
    ];
}
