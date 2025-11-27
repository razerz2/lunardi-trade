<x-app-layout>
    <x-slot name="header">
        <div class="flex items-center justify-between">
            <h2 class="font-semibold text-xl text-gray-800 leading-tight">
                {{ __('Status do Robô - ') }}{{ $status->symbol }}
            </h2>
            <a href="{{ route('robot.symbols') }}" class="text-blue-600 hover:text-blue-800 text-sm">
                ← Voltar para lista de ativos
            </a>
        </div>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            @if(session('status'))
            <div class="mb-4 bg-green-100 border border-green-400 text-green-700 px-4 py-3 rounded">
                {{ session('status') }}
            </div>
            @endif

            <!-- Informações do Ativo -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <h3 class="text-lg font-semibold mb-4">Informações do Ativo</h3>
                    <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <p class="text-sm text-gray-600">Símbolo</p>
                            <p class="text-lg font-semibold">{{ $status->symbol }}</p>
                        </div>
                        @if($tradingSymbol)
                        <div>
                            <p class="text-sm text-gray-600">Última Sincronização</p>
                            <p class="text-lg font-semibold">
                                @if($tradingSymbol->last_synced_at)
                                    {{ $tradingSymbol->last_synced_at->diffForHumans() }}
                                @else
                                    <span class="text-gray-400">Nunca sincronizado</span>
                                @endif
                            </p>
                        </div>
                        <div>
                            <p class="text-sm text-gray-600">Status no Sistema</p>
                            <p class="text-lg font-semibold">
                                @if($tradingSymbol->is_enabled)
                                    <span class="text-green-600">✓ Habilitado</span>
                                @else
                                    <span class="text-red-600">✗ Desabilitado</span>
                                @endif
                            </p>
                        </div>
                        @endif
                        @if($controlFlag)
                        <div>
                            <p class="text-sm text-gray-600">Status de Operação</p>
                            <p class="text-lg font-semibold">
                                @if(strtolower($controlFlag->trading_status) === 'start')
                                    <span class="text-green-600">▶ Em Operação</span>
                                @elseif(strtolower($controlFlag->trading_status) === 'stop')
                                    <span class="text-red-600">⏸ Parado</span>
                                @else
                                    <span class="text-yellow-600">🔄 Reiniciando</span>
                                @endif
                            </p>
                        </div>
                        @endif
                    </div>
                    @if($tradingSymbol && $tradingSymbol->description)
                    <div class="mt-4 pt-4 border-t">
                        <p class="text-sm text-gray-600">Descrição</p>
                        <p class="text-sm text-gray-800">{{ $tradingSymbol->description }}</p>
                    </div>
                    @endif
                </div>
            </div>

            <!-- Controles START/STOP/RESTART -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <h3 class="text-lg font-semibold mb-4">Controle do Ativo</h3>
                    <form method="POST" action="{{ route('robot.symbol.control', $status->symbol) }}" class="flex flex-wrap gap-4">
                        @csrf
                        <button type="submit" name="status" value="start" 
                                class="bg-green-500 hover:bg-green-700 text-white font-bold py-2 px-6 rounded-lg transition duration-150 ease-in-out">
                            <div class="text-xl mb-1">▶</div>
                            <div class="text-lg">Iniciar</div>
                        </button>
                        <button type="submit" name="status" value="stop" 
                                class="bg-red-500 hover:bg-red-700 text-white font-bold py-2 px-6 rounded-lg transition duration-150 ease-in-out">
                            <div class="text-xl mb-1">⏸</div>
                            <div class="text-lg">Parar</div>
                        </button>
                        <button type="submit" name="status" value="restart" 
                                class="bg-yellow-500 hover:bg-yellow-700 text-white font-bold py-2 px-6 rounded-lg transition duration-150 ease-in-out">
                            <div class="text-xl mb-1">🔄</div>
                            <div class="text-lg">Reiniciar</div>
                        </button>
                    </form>
                </div>
            </div>

            <!-- Cards de Resumo -->
            <div class="grid grid-cols-1 md:grid-cols-3 gap-6 mb-6">
                <!-- Etapa Atual -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h5 class="font-semibold text-gray-600 mb-2">Etapa Atual</h5>
                        <h3 id="stage" class="text-2xl font-bold text-gray-900 mb-2">
                            {{ $status->current_stage ?? 'idle' }}
                        </h3>
                        <p id="message" class="text-sm text-gray-600 mb-3 min-h-[3rem]">
                            {{ $status->message ?? 'Sem mensagem' }}
                        </p>
                        <p class="text-xs text-gray-500">
                            <strong>Atualizado:</strong> 
                            <span id="updated_at">{{ $status->updated_at ? $status->updated_at->diffForHumans() : 'Nunca' }}</span>
                        </p>
                    </div>
                </div>

                <!-- Sinal de Volume -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h5 class="font-semibold text-gray-600 mb-2">Sinal de Volume</h5>
                        <h3 id="volume" class="text-2xl font-bold text-gray-900 mb-2">
                            {{ $status->last_volume_signal ?? '-' }}
                        </h3>
                        <p class="text-sm text-gray-500 mb-0">
                            Último sinal de volume capturado.
                        </p>
                    </div>
                </div>

                <!-- Erro Atual -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h5 class="font-semibold text-gray-600 mb-2">Erro Atual</h5>
                        <div id="error-container" class="min-h-[4rem]">
                            @if($status->last_error)
                                <pre id="error" class="text-xs whitespace-pre-wrap text-red-700 bg-red-50 p-2 rounded max-h-24 overflow-auto">{{ $status->last_error }}</pre>
                            @else
                                <p class="text-sm text-gray-500">Nenhum erro</p>
                            @endif
                        </div>
                    </div>
                </div>
            </div>

            <!-- Gráfico de Histórico de Etapas -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <h4 class="font-semibold text-lg mb-4">Histórico de Etapas</h4>
                    <div class="relative" style="height: 300px;">
                        <canvas id="stageHistoryChart"></canvas>
                    </div>
                </div>
            </div>

            <!-- JSONs: POI, CHoCH, Order Block -->
            <div class="grid grid-cols-1 md:grid-cols-3 gap-6 mb-6">
                <!-- Último POI -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h5 class="font-semibold text-lg mb-3">Último POI</h5>
                        <div id="poi-container" class="max-h-64 overflow-auto">
                            @if($status->last_poi)
                                <pre class="text-xs whitespace-pre-wrap bg-gray-50 p-4 rounded">{{ json_encode($status->last_poi, JSON_PRETTY_PRINT) }}</pre>
                            @else
                                <p class="text-gray-500 text-sm">Nenhum POI detectado ainda</p>
                            @endif
                        </div>
                    </div>
                </div>

                <!-- Último CHoCH -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h5 class="font-semibold text-lg mb-3">Último CHoCH</h5>
                        <div id="choch-container" class="max-h-64 overflow-auto">
                            @if($status->last_choch)
                                <pre class="text-xs whitespace-pre-wrap bg-gray-50 p-4 rounded">{{ json_encode($status->last_choch, JSON_PRETTY_PRINT) }}</pre>
                            @else
                                <p class="text-gray-500 text-sm">Nenhum CHoCH detectado ainda</p>
                            @endif
                        </div>
                    </div>
                </div>

                <!-- Último Order Block -->
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <h5 class="font-semibold text-lg mb-3">Último Order Block</h5>
                        <div id="ob-container" class="max-h-64 overflow-auto">
                            @if($status->last_ob)
                                <pre class="text-xs whitespace-pre-wrap bg-gray-50 p-4 rounded">{{ json_encode($status->last_ob, JSON_PRETTY_PRINT) }}</pre>
                            @else
                                <p class="text-gray-500 text-sm">Nenhum Order Block identificado ainda</p>
                            @endif
                        </div>
                    </div>
                </div>
            </div>

            <!-- Trades Recentes -->
            @if(isset($trades) && $trades->isNotEmpty())
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <h4 class="font-semibold text-lg mb-4">Trades Recentes (últimos 20)</h4>
                    <div class="overflow-x-auto">
                        <table class="min-w-full divide-y divide-gray-200">
                            <thead class="bg-gray-50">
                                <tr>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Ticket</th>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Direção</th>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Volume</th>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Entry</th>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Profit</th>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Aberto em</th>
                                    <th class="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">Status</th>
                                </tr>
                            </thead>
                            <tbody class="bg-white divide-y divide-gray-200">
                                @foreach($trades as $trade)
                                <tr>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm font-medium text-gray-900">{{ $trade->ticket }}</td>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm">
                                        <span class="px-2 py-1 rounded text-xs font-semibold {{ $trade->direction === 'buy' ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800' }}">
                                            {{ strtoupper($trade->direction) }}
                                        </span>
                                    </td>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm text-gray-700">{{ $trade->lot_size }}</td>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm text-gray-700">{{ number_format($trade->entry_price, 5) }}</td>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm font-semibold {{ $trade->profit >= 0 ? 'text-green-600' : 'text-red-600' }}">
                                        {{ $trade->profit ? number_format($trade->profit, 2) : '-' }}
                                    </td>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm text-gray-500">
                                        @if($trade->opened_at)
                                            {{ \Carbon\Carbon::parse($trade->opened_at)->format('d/m/Y H:i') }}
                                        @else
                                            -
                                        @endif
                                    </td>
                                    <td class="px-4 py-3 whitespace-nowrap text-sm">
                                        @if($trade->closed_at)
                                            <span class="px-2 py-1 rounded text-xs font-semibold bg-gray-100 text-gray-800">Fechado</span>
                                        @else
                                            <span class="px-2 py-1 rounded text-xs font-semibold bg-blue-100 text-blue-800">Aberto</span>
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

            <!-- Indicador de Atualização -->
            <div class="text-center">
                <p class="text-sm text-gray-500">
                    Atualização automática em tempo real (500ms)
                    <span id="status-indicator" class="ml-2 inline-block w-2 h-2 bg-green-500 rounded-full animate-pulse"></span>
                </p>
            </div>
        </div>
    </div>

    @push('scripts')
    <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.0/dist/chart.umd.min.js"></script>
    <script>
        // Dados do histórico vindos do backend
        const history = @json($history);
        const stageMap = @json($stageMap);

        // Preparar dados para o gráfico
        const labels = history.map(h => {
            const date = new Date(h.created_at);
            return date.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
        });
        
        const data = history.map(h => stageMap[h.stage] ?? 0);
        
        // Criar mapeamento reverso para labels
        const stageLabels = {};
        Object.keys(stageMap).forEach(key => {
            stageLabels[stageMap[key]] = key.split('_').map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
        });

        // Criar gráfico
        const ctx = document.getElementById('stageHistoryChart');
        let stageChart = null;

        if (ctx && history.length > 0) {
            stageChart = new Chart(ctx, {
                type: 'line',
                data: {
                    labels: labels,
                    datasets: [{
                        label: 'Etapas do robô',
                        data: data,
                        borderColor: 'rgb(59, 130, 246)',
                        backgroundColor: 'rgba(59, 130, 246, 0.1)',
                        borderWidth: 2,
                        fill: true,
                        tension: 0.4,
                        pointRadius: 3,
                        pointHoverRadius: 5
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    plugins: {
                        legend: {
                            display: false
                        },
                        tooltip: {
                            callbacks: {
                                label: function(context) {
                                    const v = context.raw;
                                    const label = stageLabels[v] ?? 'Unknown';
                                    const historyItem = history[context.dataIndex];
                                    return label + (historyItem.message ? ': ' + historyItem.message.substring(0, 30) : '');
                                }
                            }
                        }
                    },
                    scales: {
                        y: {
                            ticks: {
                                callback: function(value) {
                                    return stageLabels[value] ?? value;
                                },
                                stepSize: 1
                            },
                            grid: {
                                color: 'rgba(0, 0, 0, 0.05)'
                            }
                        },
                        x: {
                            grid: {
                                color: 'rgba(0, 0, 0, 0.05)'
                            }
                        }
                    }
                }
            });
        } else if (ctx) {
            // Se não houver histórico, mostrar mensagem
            ctx.parentElement.innerHTML = '<p class="text-gray-500 text-center py-8">Aguardando histórico de etapas...</p>';
        }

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
            fetch("{{ route('robot.symbol.json', $status->symbol) }}", {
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
                const stageEl = document.getElementById('stage');
                if (stageEl) {
                    stageEl.textContent = formatStage(stage);
                }

                // Atualizar mensagem
                const messageEl = document.getElementById('message');
                if (messageEl) {
                    messageEl.textContent = data.message || 'Nenhuma mensagem disponível';
                }

                // Atualizar última atualização
                const updatedEl = document.getElementById('updated_at');
                if (updatedEl) {
                    updatedEl.textContent = formatDate(data.updated_at);
                }

                // Atualizar Volume
                const volumeEl = document.getElementById('volume');
                if (volumeEl) {
                    volumeEl.textContent = data.last_volume_signal ? 
                        data.last_volume_signal.charAt(0).toUpperCase() + data.last_volume_signal.slice(1) : 
                        '-';
                }

                // Atualizar POI
                const poiContainer = document.getElementById('poi-container');
                const poiJson = formatJSON(data.last_poi);
                if (poiContainer) {
                    if (poiJson) {
                        const pre = document.createElement('pre');
                        pre.className = 'text-xs whitespace-pre-wrap bg-gray-50 p-4 rounded';
                        pre.textContent = poiJson;
                        poiContainer.innerHTML = '';
                        poiContainer.appendChild(pre);
                    } else {
                        poiContainer.innerHTML = '<p class="text-gray-500 text-sm">Nenhum POI detectado ainda</p>';
                    }
                }

                // Atualizar CHoCH
                const chochContainer = document.getElementById('choch-container');
                const chochJson = formatJSON(data.last_choch);
                if (chochContainer) {
                    if (chochJson) {
                        const pre = document.createElement('pre');
                        pre.className = 'text-xs whitespace-pre-wrap bg-gray-50 p-4 rounded';
                        pre.textContent = chochJson;
                        chochContainer.innerHTML = '';
                        chochContainer.appendChild(pre);
                    } else {
                        chochContainer.innerHTML = '<p class="text-gray-500 text-sm">Nenhum CHoCH detectado ainda</p>';
                    }
                }

                // Atualizar Order Block
                const obContainer = document.getElementById('ob-container');
                const obJson = formatJSON(data.last_ob);
                if (obContainer) {
                    if (obJson) {
                        const pre = document.createElement('pre');
                        pre.className = 'text-xs whitespace-pre-wrap bg-gray-50 p-4 rounded';
                        pre.textContent = obJson;
                        obContainer.innerHTML = '';
                        obContainer.appendChild(pre);
                    } else {
                        obContainer.innerHTML = '<p class="text-gray-500 text-sm">Nenhum Order Block identificado ainda</p>';
                    }
                }

                // Atualizar Erro
                const errorContainer = document.getElementById('error-container');
                if (errorContainer) {
                    if (data.last_error) {
                        errorContainer.innerHTML = '<pre class="text-xs whitespace-pre-wrap text-red-700 bg-red-50 p-2 rounded max-h-24 overflow-auto">' + 
                            data.last_error + '</pre>';
                    } else {
                        errorContainer.innerHTML = '<p class="text-sm text-gray-500">Nenhum erro</p>';
                    }
                }

                // Atualizar indicador de status
                const indicator = document.getElementById('status-indicator');
                if (indicator) {
                    indicator.classList.remove('bg-red-500', 'bg-yellow-500');
                    indicator.classList.add('bg-green-500');
                }
            })
            .catch(err => {
                console.error("Erro ao carregar status do robô:", err);
                // Mostrar erro no indicador
                const indicator = document.getElementById('status-indicator');
                if (indicator) {
                    indicator.classList.remove('bg-green-500', 'bg-yellow-500');
                    indicator.classList.add('bg-red-500');
                }
            });
        }

        // Atualizar a cada 500ms
        setInterval(updateStatus, 500);

        // Atualizar ao carregar a página
        updateStatus();
    </script>
    @endpush
</x-app-layout>
