<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('control_flags', function (Blueprint $table) {
            $table->id();
            $table->string('trading_status')->default('stop'); // 'start', 'stop', 'restart'
            $table->timestamp('updated_at')->useCurrent()->useCurrentOnUpdate();
        });
        
        // Inserir registro inicial
        DB::table('control_flags')->insert([
            'id' => 1,
            'trading_status' => 'stop',
            'updated_at' => now(),
        ]);
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('control_flags');
    }
};
