<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            {{ __('Status do Robô') }}
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            <!-- Card Principal -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <div class="flex items-center justify-between mb-4">
                        <h3 class="text-lg font-semibold">Etapa Atual</h3>
                        <span id="stage-badge" class="px-4 py-2 rounded-full text-sm font-semibold bg-gray-100 text-gray-800">
                            Carregando...
                        </span>
                    </div>
                    
                    <p id="message" class="text-gray-700 mb-4">
                        Carregando...
                    </p>
                    
                    <p class="text-sm text-gray-500">
                        <strong>Última atualização:</strong> 
                        <span id="updated_at">Carregando...</span>
                    </p>
                </div>
            </div>

            <!-- Grid de Informações -->
            <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
                <!-- Último POI -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h4 class="font-semibold text-lg mb-3">Último POI Detectado</h4>
                        <div id="poi-container">
                            <p class="text-gray-500 text-sm">Carregando...</p>
                        </div>
                    </div>
                </div>

                <!-- Sinal de Volume -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h4 class="font-semibold text-lg mb-3">Sinal de Volume</h4>
                        <div id="volume-container">
                            <p class="text-gray-500 text-sm">Carregando...</p>
                        </div>
                    </div>
                </div>

                <!-- Último CHoCH -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h4 class="font-semibold text-lg mb-3">Último CHoCH</h4>
                        <div id="choch-container">
                            <p class="text-gray-500 text-sm">Carregando...</p>
                        </div>
                    </div>
                </div>

                <!-- Último Order Block -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h4 class="font-semibold text-lg mb-3">Último Order Block</h4>
                        <div id="ob-container">
                            <p class="text-gray-500 text-sm">Carregando...</p>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Erro (se houver) -->
            <div id="error-container" class="mt-6 hidden">
                <div class="bg-red-50 border border-red-200 overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h4 class="font-semibold text-lg mb-3 text-red-800">Último Erro</h4>
                        <div class="bg-red-100 p-4 rounded">
                            <pre id="error" class="text-xs whitespace-pre-wrap text-red-900"></pre>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Indicador de Atualização -->
            <div class="mt-6 text-center">
                <p class="text-sm text-gray-500">
                    Atualização automática em tempo real (500ms)
                    <span id="status-indicator" class="ml-2 inline-block w-2 h-2 bg-green-500 rounded-full animate-pulse"></span>
                </p>
            </div>
        </div>
    </div>

    @push('scripts')
    <script>
        // Função para obter classe CSS do badge baseado no stage
        function getStageBadgeClass(stage) {
            const classes = {
                'idle': 'bg-gray-100 text-gray-800',
                'scanning_htf': 'bg-blue-100 text-blue-800',
                'in_poi': 'bg-yellow-100 text-yellow-800',
                'checking_volume': 'bg-purple-100 text-purple-800',
                'volume_ok': 'bg-green-100 text-green-800',
                'awaiting_choch': 'bg-orange-100 text-orange-800',
                'awaiting_retest': 'bg-indigo-100 text-indigo-800',
                'entry_triggered': 'bg-green-500 text-white',
                'entry_blocked': 'bg-yellow-500 text-white',
                'entry_error': 'bg-red-500 text-white',
                'trade_management': 'bg-teal-100 text-teal-800',
                'error': 'bg-red-100 text-red-800',
                // Stages legados (compatibilidade)
                'waiting_choch': 'bg-orange-100 text-orange-800',
                'choch_detected': 'bg-orange-100 text-orange-800',
                'waiting_retest': 'bg-indigo-100 text-indigo-800'
            };
            return classes[stage] || 'bg-gray-100 text-gray-800';
        }

        // Função para obter classe CSS do badge de volume
        function getVolumeBadgeClass(signal) {
            const classes = {
                'divergence': 'bg-blue-100 text-blue-800',
                'hvn': 'bg-purple-100 text-purple-800',
                'both': 'bg-green-100 text-green-800',
                'none': 'bg-gray-100 text-gray-800'
            };
            return classes[signal] || 'bg-gray-100 text-gray-800';
        }

        // Função para formatar texto do stage
        function formatStage(stage) {
            if (!stage) return 'N/A';
            return stage.split('_').map(word => 
                word.charAt(0).toUpperCase() + word.slice(1)
            ).join(' ');
        }

        // Função para formatar data
        function formatDate(dateString) {
            if (!dateString) return 'Nunca';
            try {
                const date = new Date(dateString);
                const now = new Date();
                const diff = Math.floor((now - date) / 1000);
                
                if (diff < 60) return `${diff} segundos atrás`;
                if (diff < 3600) return `${Math.floor(diff / 60)} minutos atrás`;
                if (diff < 86400) return `${Math.floor(diff / 3600)} horas atrás`;
                return date.toLocaleString('pt-BR');
            } catch (e) {
                return dateString;
            }
        }

        // Função para formatar JSON
        function formatJSON(json) {
            if (!json || (typeof json === 'object' && Object.keys(json).length === 0)) {
                return null;
            }
            try {
                const obj = typeof json === 'string' ? JSON.parse(json) : json;
                return JSON.stringify(obj, null, 2);
            } catch (e) {
                return json;
            }
        }

        // Função principal de atualização
        function updateStatus() {
            fetch("{{ route('robot.status.json') }}", {
                method: 'GET',
                headers: {
                    'Accept': 'application/json',
                    'X-Requested-With': 'XMLHttpRequest',
                    'X-CSRF-TOKEN': document.querySelector('meta[name="csrf-token"]').content
                }
            })
            .then(response => {
                if (!response.ok) {
                    throw new Error('Network response was not ok');
                }
                return response.json();
            })
            .then(data => {
                // Atualizar etapa atual
                const stage = data.current_stage || 'idle';
                const stageBadge = document.getElementById('stage-badge');
                stageBadge.innerText = formatStage(stage);
                stageBadge.className = 'px-4 py-2 rounded-full text-sm font-semibold ' + getStageBadgeClass(stage);

                // Atualizar mensagem
                const messageEl = document.getElementById('message');
                messageEl.textContent = data.message || 'Nenhuma mensagem disponível';
                messageEl.className = 'text-gray-700 mb-4';

                // Atualizar última atualização
                document.getElementById('updated_at').innerText = formatDate(data.updated_at);

                // Atualizar POI
                const poiContainer = document.getElementById('poi-container');
                const poiJson = formatJSON(data.last_poi);
                if (poiJson) {
                    const pre = document.createElement('pre');
                    pre.className = 'text-xs whitespace-pre-wrap';
                    pre.textContent = poiJson;
                    const div = document.createElement('div');
                    div.className = 'bg-gray-50 p-4 rounded';
                    div.appendChild(pre);
                    poiContainer.innerHTML = '';
                    poiContainer.appendChild(div);
                } else {
                    poiContainer.innerHTML = '<p class="text-gray-500 text-sm">Nenhum POI detectado ainda</p>';
                }

                // Atualizar Volume
                const volumeContainer = document.getElementById('volume-container');
                if (data.last_volume_signal) {
                    volumeContainer.innerHTML = '<span class="px-3 py-1 rounded-full text-sm font-semibold ' + 
                        getVolumeBadgeClass(data.last_volume_signal) + '">' + 
                        data.last_volume_signal.charAt(0).toUpperCase() + data.last_volume_signal.slice(1) + 
                        '</span>';
                } else {
                    volumeContainer.innerHTML = '<p class="text-gray-500 text-sm">Nenhum sinal de volume detectado</p>';
                }

                // Atualizar CHoCH
                const chochContainer = document.getElementById('choch-container');
                const chochJson = formatJSON(data.last_choch);
                if (chochJson) {
                    const pre = document.createElement('pre');
                    pre.className = 'text-xs whitespace-pre-wrap';
                    pre.textContent = chochJson;
                    const div = document.createElement('div');
                    div.className = 'bg-gray-50 p-4 rounded';
                    div.appendChild(pre);
                    chochContainer.innerHTML = '';
                    chochContainer.appendChild(div);
                } else {
                    chochContainer.innerHTML = '<p class="text-gray-500 text-sm">Nenhum CHoCH detectado ainda</p>';
                }

                // Atualizar Order Block
                const obContainer = document.getElementById('ob-container');
                const obJson = formatJSON(data.last_ob);
                if (obJson) {
                    const pre = document.createElement('pre');
                    pre.className = 'text-xs whitespace-pre-wrap';
                    pre.textContent = obJson;
                    const div = document.createElement('div');
                    div.className = 'bg-gray-50 p-4 rounded';
                    div.appendChild(pre);
                    obContainer.innerHTML = '';
                    obContainer.appendChild(div);
                } else {
                    obContainer.innerHTML = '<p class="text-gray-500 text-sm">Nenhum Order Block identificado ainda</p>';
                }

                // Atualizar Erro
                const errorContainer = document.getElementById('error-container');
                const errorEl = document.getElementById('error');
                if (data.last_error) {
                    errorEl.textContent = data.last_error;
                    errorContainer.classList.remove('hidden');
                } else {
                    errorEl.textContent = '';
                    errorContainer.classList.add('hidden');
                }

                // Atualizar indicador de status
                const indicator = document.getElementById('status-indicator');
                indicator.classList.remove('bg-red-500', 'bg-yellow-500');
                indicator.classList.add('bg-green-500');
            })
            .catch(err => {
                console.error("Erro ao carregar status do robô:", err);
                // Mostrar erro no indicador
                const indicator = document.getElementById('status-indicator');
                indicator.classList.remove('bg-green-500', 'bg-yellow-500');
                indicator.classList.add('bg-red-500');
                
                // Mostrar mensagem de erro (sem alterar o texto principal para não perder contexto)
                // O indicador visual já mostra o problema
            });
        }

        // Atualizar a cada 500ms
        setInterval(updateStatus, 500);

        // Atualizar ao carregar a página
        updateStatus();
    </script>
    @endpush
</x-app-layout>
