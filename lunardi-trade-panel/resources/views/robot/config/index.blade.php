<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            {{ __('Configuração do Robô') }}
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            @if(session('status'))
            <div class="mb-4 bg-green-100 border border-green-400 text-green-700 px-4 py-3 rounded">
                {{ session('status') }}
            </div>
            @endif

            @if($errors->any())
            <div class="mb-4 bg-red-100 border border-red-400 text-red-700 px-4 py-3 rounded">
                <ul>
                    @foreach($errors->all() as $error)
                        <li>{{ $error }}</li>
                    @endforeach
                </ul>
            </div>
            @endif

            <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
                <!-- Card: Sincronismo de Ativos -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h3 class="text-lg font-semibold text-gray-900 mb-4">Sincronismo de Ativos</h3>
                        <p class="text-sm text-gray-600 mb-4">
                            Sincroniza todos os símbolos disponíveis no MetaTrader 5 com o banco de dados.
                            O EA processará este pedido automaticamente.
                        </p>
                        <form method="POST" action="{{ route('robot.config.sync-symbols') }}">
                            @csrf
                            <button type="submit" 
                                    class="w-full bg-blue-600 hover:bg-blue-700 text-white font-semibold py-3 px-4 rounded-lg transition duration-150">
                                🔄 Sincronizar Ativos (MT5 → Banco)
                            </button>
                        </form>
                    </div>
                </div>

                <!-- Card: Informações Gerais -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h3 class="text-lg font-semibold text-gray-900 mb-4">Informações Gerais</h3>
                        <div class="space-y-3">
                            <div class="flex justify-between items-center">
                                <span class="text-sm text-gray-600">Total de Símbolos:</span>
                                <span class="text-lg font-semibold text-gray-900">{{ $totalSymbols }}</span>
                            </div>
                            <div class="flex justify-between items-center">
                                <span class="text-sm text-gray-600">Última Sincronização:</span>
                                <span class="text-sm text-gray-700">
                                    @if($lastSyncedAt)
                                        {{ $lastSyncedAt->diffForHumans() }}
                                    @else
                                        <span class="text-gray-400">Nunca</span>
                                    @endif
                                </span>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Card: Últimos Símbolos Sincronizados -->
            @if($recentSymbols->isNotEmpty())
            <div class="mt-6 bg-white overflow-hidden shadow-sm sm:rounded-lg">
                <div class="p-6">
                    <h3 class="text-lg font-semibold text-gray-900 mb-4">Últimos Símbolos Sincronizados</h3>
                    <div class="overflow-x-auto">
                        <table class="min-w-full divide-y divide-gray-200">
                            <thead class="bg-gray-50">
                                <tr>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Símbolo</th>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Última Sincronização</th>
                                </tr>
                            </thead>
                            <tbody class="bg-white divide-y divide-gray-200">
                                @foreach($recentSymbols as $symbol)
                                <tr>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm font-medium text-gray-900">{{ $symbol->symbol }}</td>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm text-gray-500">
                                        @if($symbol->last_synced_at)
                                            {{ $symbol->last_synced_at->diffForHumans() }}
                                        @else
                                            <span class="text-gray-400">Nunca</span>
                                        @endif
                                    </td>
                                </tr>
                                @endforeach
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
            @endif

            <!-- Card: Outras Opções (Stubs) -->
            <div class="mt-6 grid grid-cols-1 md:grid-cols-2 gap-6">
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h3 class="text-lg font-semibold text-gray-900 mb-4">Limpar Histórico de Logs</h3>
                        <p class="text-sm text-gray-600 mb-4">
                            Remove logs antigos do sistema. (Funcionalidade em desenvolvimento)
                        </p>
                        <button type="button" 
                                class="w-full bg-gray-400 text-white font-semibold py-3 px-4 rounded-lg cursor-not-allowed" 
                                disabled>
                            Em Breve
                        </button>
                    </div>
                </div>

                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h3 class="text-lg font-semibold text-gray-900 mb-4">Reinicializar Status dos Símbolos</h3>
                        <p class="text-sm text-gray-600 mb-4">
                            Reseta o status de todos os símbolos. (Funcionalidade em desenvolvimento)
                        </p>
                        <button type="button" 
                                class="w-full bg-gray-400 text-white font-semibold py-3 px-4 rounded-lg cursor-not-allowed" 
                                disabled>
                            Em Breve
                        </button>
                    </div>
                </div>
            </div>
        </div>
    </div>
</x-app-layout>

