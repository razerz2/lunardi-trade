<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SymbolStatusHistory extends Model
{
    public $timestamps = false;

    protected $fillable = [
        'symbol',
        'stage',
        'message',
        'created_at',
    ];
}
