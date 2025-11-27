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
        Schema::create('symbol_robot_status', function (Blueprint $table) {
            $table->id();
            $table->string('symbol');
            $table->string('current_stage')->nullable();
            $table->text('message')->nullable();
            $table->json('last_poi')->nullable();
            $table->string('last_volume_signal')->nullable();
            $table->json('last_choch')->nullable();
            $table->json('last_ob')->nullable();
            $table->text('last_error')->nullable();
            $table->timestamps();

            $table->unique('symbol');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('symbol_robot_status');
    }
};
