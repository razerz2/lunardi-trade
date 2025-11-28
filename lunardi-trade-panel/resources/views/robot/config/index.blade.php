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
                        <form id="sync-form" method="POST" action="{{ route('robot.config.sync-symbols') }}">
                            @csrf
                            <button type="submit" id="sync-button"
                                    class="w-full bg-blue-600 hover:bg-blue-700 text-white font-semibold py-3 px-4 rounded-lg transition duration-150 disabled:opacity-50 disabled:cursor-not-allowed">
                                <span id="sync-button-text">🔄 Sincronizar Ativos (MT5 → Banco)</span>
                                <span id="sync-button-loading" class="hidden">⏳ Processando...</span>
                            </button>
                        </form>
                        <div id="sync-status" class="mt-4 hidden"></div>
                        <div id="sync-progress" class="mt-4 hidden">
                            <div class="text-sm text-gray-600 mb-2">Aguardando processamento pelo EA...</div>
                            <div class="w-full bg-gray-200 rounded-full h-2">
                                <div id="sync-progress-bar" class="bg-blue-600 h-2 rounded-full transition-all duration-300" style="width: 0%"></div>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- Card: Informações Gerais -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h3 class="text-lg font-semibold text-gray-900 mb-4">Informações Gerais</h3>
                        <div class="space-y-3">
                            <div class="flex justify-between items-center">
                                <span class="text-sm text-gray-600">Total de Símbolos:</span>
                                <span class="text-lg font-semibold text-gray-900" id="total-symbols">{{ $totalSymbols }}</span>
                            </div>
                            <div class="flex justify-between items-center">
                                <span class="text-sm text-gray-600">Última Sincronização:</span>
                                <span class="text-sm text-gray-700" id="last-sync-time">
                                    @if($lastSyncedAt)
                                        {{ $lastSyncedAt->diffForHumans() }}
                                    @else
                                        <span class="text-gray-400">Nunca</span>
                                    @endif
                                </span>
                            </div>
                            <div class="flex justify-between items-center" id="recent-sync-info" style="display: none;">
                                <span class="text-sm text-gray-600">Sincronizados (últimos 5 min):</span>
                                <span class="text-sm font-semibold text-green-600" id="recent-sync-count">0</span>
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

    @push('scripts')
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            const syncForm = document.getElementById('sync-form');
            const syncButton = document.getElementById('sync-button');
            const syncButtonText = document.getElementById('sync-button-text');
            const syncButtonLoading = document.getElementById('sync-button-loading');
            const syncStatus = document.getElementById('sync-status');
            const syncProgress = document.getElementById('sync-progress');
            const syncProgressBar = document.getElementById('sync-progress-bar');
            const totalSymbolsEl = document.getElementById('total-symbols');
            const lastSyncTimeEl = document.getElementById('last-sync-time');
            const recentSyncInfo = document.getElementById('recent-sync-info');
            const recentSyncCount = document.getElementById('recent-sync-count');

            let checkInterval = null;

            syncForm.addEventListener('submit', function(e) {
                e.preventDefault();
                
                // Desabilitar botão
                syncButton.disabled = true;
                syncButtonText.classList.add('hidden');
                syncButtonLoading.classList.remove('hidden');
                
                // Limpar status anterior
                syncStatus.classList.add('hidden');
                syncStatus.className = 'mt-4 hidden';
                
                // Mostrar progresso
                syncProgress.classList.remove('hidden');
                syncProgressBar.style.width = '10%';
                
                // Enviar requisição
                fetch('{{ route("robot.config.sync-symbols") }}', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json',
                        'X-CSRF-TOKEN': document.querySelector('meta[name="csrf-token"]').content,
                        'X-Requested-With': 'XMLHttpRequest'
                    },
                    body: JSON.stringify({})
                })
                .then(response => response.json())
                .then(data => {
                    if (data.success) {
                        syncStatus.className = 'mt-4 p-4 bg-blue-100 border border-blue-400 text-blue-700 rounded';
                        syncStatus.textContent = data.message;
                        syncStatus.classList.remove('hidden');
                        syncProgressBar.style.width = '30%';
                        
                        // Iniciar verificação de status
                        startStatusCheck();
                    } else {
                        throw new Error(data.error || 'Erro desconhecido');
                    }
                })
                .catch(error => {
                    syncStatus.className = 'mt-4 p-4 bg-red-100 border border-red-400 text-red-700 rounded';
                    syncStatus.textContent = 'Erro: ' + error.message;
                    syncStatus.classList.remove('hidden');
                    syncProgress.classList.add('hidden');
                    
                    // Reabilitar botão
                    syncButton.disabled = false;
                    syncButtonText.classList.remove('hidden');
                    syncButtonLoading.classList.add('hidden');
                });
            });

            function startStatusCheck() {
                let attempts = 0;
                const maxAttempts = 60; // 60 tentativas = 30 segundos (500ms cada)
                let progress = 30;
                
                checkInterval = setInterval(function() {
                    attempts++;
                    progress = Math.min(30 + (attempts * 1.5), 90);
                    syncProgressBar.style.width = progress + '%';
                    
                    fetch('{{ route("robot.config.sync-status") }}', {
                        method: 'GET',
                        headers: {
                            'Accept': 'application/json',
                            'X-Requested-With': 'XMLHttpRequest'
                        }
                    })
                    .then(response => response.json())
                    .then(data => {
                        // Atualizar estatísticas
                        totalSymbolsEl.textContent = data.total_symbols || 0;
                        
                        if (data.last_synced_at) {
                            const lastSync = new Date(data.last_synced_at);
                            const now = new Date();
                            const diff = Math.floor((now - lastSync) / 1000);
                            
                            if (diff < 60) {
                                lastSyncTimeEl.innerHTML = '<span class="text-green-600 font-semibold">Há ' + diff + ' segundos</span>';
                            } else if (diff < 3600) {
                                lastSyncTimeEl.innerHTML = '<span class="text-green-600 font-semibold">Há ' + Math.floor(diff / 60) + ' minutos</span>';
                            } else {
                                lastSyncTimeEl.textContent = lastSync.toLocaleString('pt-BR');
                            }
                        }
                        
                        // Verificar se a sincronização foi concluída
                        if (!data.has_pending_request && data.recent_synced_count > 0) {
                            clearInterval(checkInterval);
                            syncProgressBar.style.width = '100%';
                            
                            setTimeout(function() {
                                syncProgress.classList.add('hidden');
                                syncStatus.className = 'mt-4 p-4 bg-green-100 border border-green-400 text-green-700 rounded';
                                syncStatus.innerHTML = '✅ Sincronização concluída! <strong>' + data.recent_synced_count + '</strong> ativos sincronizados.';
                                syncStatus.classList.remove('hidden');
                                
                                // Mostrar informação de sincronização recente
                                recentSyncInfo.style.display = 'flex';
                                recentSyncCount.textContent = data.recent_synced_count;
                                
                                // Reabilitar botão
                                syncButton.disabled = false;
                                syncButtonText.classList.remove('hidden');
                                syncButtonLoading.classList.add('hidden');
                                
                                // Recarregar página após 3 segundos para atualizar lista
                                setTimeout(function() {
                                    window.location.reload();
                                }, 3000);
                            }, 500);
                        } else if (attempts >= maxAttempts) {
                            clearInterval(checkInterval);
                            syncProgress.classList.add('hidden');
                            syncStatus.className = 'mt-4 p-4 bg-yellow-100 border border-yellow-400 text-yellow-700 rounded';
                            syncStatus.textContent = '⏳ Sincronização ainda em processamento. Verifique novamente em alguns instantes.';
                            syncStatus.classList.remove('hidden');
                            
                            // Reabilitar botão
                            syncButton.disabled = false;
                            syncButtonText.classList.remove('hidden');
                            syncButtonLoading.classList.add('hidden');
                        }
                    })
                    .catch(error => {
                        console.error('Erro ao verificar status:', error);
                    });
                }, 500);
            }
        });
    </script>
    @endpush
</x-app-layout>

