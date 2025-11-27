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
        Schema::create('symbol_status_history', function (Blueprint $table) {
            $table->id();
            $table->string('symbol');          // ex: 'EURUSD'
            $table->string('stage');           // ex: 'scanning_htf', 'in_poi', etc.
            $table->text('message')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->index(['symbol', 'created_at']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('symbol_status_history');
    }
};
