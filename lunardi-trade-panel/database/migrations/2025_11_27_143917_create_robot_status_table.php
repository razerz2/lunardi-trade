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
        Schema::create('robot_status', function (Blueprint $table) {
            $table->id();
            $table->string('current_stage')->nullable();     // etapa atual
            $table->text('message')->nullable();             // mensagem adicional
            $table->text('last_poi')->nullable();            // supply/demand zone (JSON)
            $table->string('last_volume_signal')->nullable(); // divergence, hvn, both, none
            $table->text('last_choch')->nullable();          // dados CHoCH (JSON)
            $table->text('last_ob')->nullable();             // dados Order Block (JSON)
            $table->text('last_error')->nullable();          // erros do robô
            $table->timestamps();
        });
        
        // Inserir registro inicial se não existir
        if (!DB::table('robot_status')->where('id', 1)->exists()) {
            DB::table('robot_status')->insert([
                'id' => 1,
                'current_stage' => 'idle',
                'message' => 'Aguardando primeiros dados do EA',
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('robot_status');
    }
};
