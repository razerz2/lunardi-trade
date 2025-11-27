<?php

namespace Database\Seeders;

use App\Models\RobotStatus;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class RobotStatusSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        RobotStatus::updateOrCreate(
            ['id' => 1],
            [
                'current_stage' => 'idle',
                'message' => 'Aguardando primeiros dados do EA',
                'updated_at' => now()
            ]
        );
        
        $this->command->info('Status do robô inicializado com sucesso!');
    }
}
