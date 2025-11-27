<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use App\Models\SymbolControlFlag;

class SymbolControlFlagsSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $symbols = ['EURUSD', 'GBPUSD', 'XAUUSD', 'US30', 'BTCUSD']; // ajustar conforme necessário

        foreach ($symbols as $sym) {
            SymbolControlFlag::updateOrCreate(
                ['symbol' => $sym],
                ['trading_status' => 'start']
            );
        }
    }
}
