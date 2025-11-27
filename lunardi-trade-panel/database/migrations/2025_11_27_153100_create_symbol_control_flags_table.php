<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('symbol_control_flags', function (Blueprint $table) {
            $table->id();
            $table->string('symbol'); // ex: 'EURUSD'
            $table->string('trading_status')->default('start'); // start, stop, restart
            $table->timestamps();

            $table->unique('symbol');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('symbol_control_flags');
    }
};
