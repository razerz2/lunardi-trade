<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SystemFlag extends Model
{
    protected $table = 'system_flags';
    
    protected $primaryKey = 'key';
    
    public $incrementing = false;
    
    protected $keyType = 'string';

    protected $fillable = [
        'key',
        'value',
        'updated_at',
    ];

    protected $casts = [
        'updated_at' => 'datetime',
    ];

    public $timestamps = false;
}
