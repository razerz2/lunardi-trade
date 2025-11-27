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
        Schema::create('trades', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('ticket')->index();
            $table->string('symbol');
            $table->string('direction'); // 'buy' or 'sell'
            $table->decimal('lot_size', 10, 2);
            $table->decimal('entry_price', 10, 5);
            $table->decimal('stop_loss', 10, 5);
            $table->decimal('take_profit', 10, 5);
            $table->decimal('exit_price', 10, 5)->nullable();
            $table->decimal('profit', 10, 2)->nullable();
            $table->string('htf_timeframe');
            $table->string('ltf_timeframe');
            $table->string('poi_type'); // 'supply' or 'demand'
            $table->string('volume_signal')->nullable(); // 'divergence', 'hvn', 'both', 'none'
            $table->text('setup_description')->nullable();
            $table->timestamp('opened_at');
            $table->timestamp('closed_at')->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('trades');
    }
};
