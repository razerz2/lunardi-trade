<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Trade extends Model
{
    protected $fillable = [
        'ticket',
        'symbol',
        'direction',
        'lot_size',
        'entry_price',
        'stop_loss',
        'take_profit',
        'exit_price',
        'profit',
        'htf_timeframe',
        'ltf_timeframe',
        'poi_type',
        'volume_signal',
        'setup_description',
        'opened_at',
        'closed_at',
    ];

    protected $casts = [
        'lot_size' => 'decimal:2',
        'entry_price' => 'decimal:5',
        'stop_loss' => 'decimal:5',
        'take_profit' => 'decimal:5',
        'exit_price' => 'decimal:5',
        'profit' => 'decimal:2',
        'opened_at' => 'datetime',
        'closed_at' => 'datetime',
    ];

    public function isClosed(): bool
    {
        return !is_null($this->closed_at);
    }

    public function isWin(): bool
    {
        return $this->isClosed() && $this->profit > 0;
    }

    public function isLoss(): bool
    {
        return $this->isClosed() && $this->profit <= 0;
    }
}
