<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class AdminUserSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        // Criar ou atualizar usuário admin
        User::updateOrCreate(
            ['email' => 'admin@admin.com'],
            [
                'name' => 'Admin',
                'password' => bcrypt('123456'),
            ]
        );
        
        $this->command->info('Usuário admin criado/atualizado com sucesso!');
        $this->command->info('Email: admin@admin.com');
        $this->command->info('Senha: 123456');
    }
}
