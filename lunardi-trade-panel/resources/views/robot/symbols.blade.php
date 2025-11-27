<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            {{ __('Dashboard - Controle por Ativo') }}
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            @if(session('status'))
            <div class="mb-4 bg-green-100 border border-green-400 text-green-700 px-4 py-3 rounded">
                {{ session('status') }}
            </div>
            @endif

            <div class="mb-4 flex flex-col md:flex-row md:items-center md:justify-between">
                <div class="text-sm text-gray-600 mb-4 md:mb-0">
                    <span class="inline-block w-2 h-2 bg-green-500 rounded-full animate-pulse mr-2" id="status-indicator"></span>
                    Atualização automática em tempo real (1s)
                </div>
            </div>

            @if($symbols->isEmpty())
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6 text-center py-8 text-gray-500">
                        <p>Nenhum ativo encontrado. Execute a sincronização de ativos na página de Configuração.</p>
                    </div>
                </div>
            @else
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6">
                        <div class="overflow-x-auto">
                            <table id="symbolsTable" class="min-w-full divide-y divide-gray-200">
                                <thead class="bg-gray-50">
                                    <tr>
                                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Símbolo</th>
                                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Etapa</th>
                                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Mensagem</th>
                                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Volume</th>
                                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Última Atualização</th>
                                        <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Ações</th>
                                    </tr>
                                </thead>
                                <tbody class="bg-white divide-y divide-gray-200" id="symbolsTableBody">
                                    @foreach($symbols as $symbol)
                                        @php
                                            $stage = $symbol->current_stage ?? 'idle';
                                            $stageConfig = [
                                                'idle' => ['class' => 'bg-gray-100 text-gray-800', 'label' => 'Idle'],
                                                'scanning_htf' => ['class' => 'bg-blue-100 text-blue-800', 'label' => 'Scanning HTF'],
                                                'in_poi' => ['class' => 'bg-yellow-100 text-yellow-800', 'label' => 'In POI'],
                                                'checking_volume' => ['class' => 'bg-purple-100 text-purple-800', 'label' => 'Checking Volume'],
                                                'volume_ok' => ['class' => 'bg-green-100 text-green-800', 'label' => 'Volume OK'],
                                                'awaiting_choch' => ['class' => 'bg-orange-100 text-orange-800', 'label' => 'Aguardando CHoCH'],
                                                'awaiting_retest' => ['class' => 'bg-indigo-100 text-indigo-800', 'label' => 'Aguardando Reteste'],
                                                'entry_triggered' => ['class' => 'bg-green-500 text-white', 'label' => 'Entry Triggered'],
                                                'entry_blocked' => ['class' => 'bg-yellow-500 text-white', 'label' => 'Entry Bloqueada'],
                                                'entry_error' => ['class' => 'bg-red-500 text-white', 'label' => 'Erro na Entrada'],
                                                'trade_management' => ['class' => 'bg-teal-100 text-teal-800', 'label' => 'Trade Management'],
                                                'error' => ['class' => 'bg-red-100 text-red-800', 'label' => 'Error'],
                                                // Stages legados (compatibilidade)
                                                'waiting_choch' => ['class' => 'bg-orange-100 text-orange-800', 'label' => 'Aguardando CHoCH'],
                                                'choch_detected' => ['class' => 'bg-orange-100 text-orange-800', 'label' => 'CHoCH Detected'],
                                                'waiting_retest' => ['class' => 'bg-indigo-100 text-indigo-800', 'label' => 'Aguardando Reteste']
                                            ];
                                            $config = $stageConfig[$stage] ?? $stageConfig['idle'];
                                            $volumeConfig = [
                                                'divergence' => ['class' => 'bg-blue-100 text-blue-800', 'label' => 'Divergence'],
                                                'hvn' => ['class' => 'bg-purple-100 text-purple-800', 'label' => 'HVN'],
                                                'both' => ['class' => 'bg-green-100 text-green-800', 'label' => 'Both'],
                                                'none' => ['class' => 'bg-gray-100 text-gray-800', 'label' => 'None']
                                            ];
                                            $volumeInfo = $volumeConfig[$symbol->last_volume_signal ?? 'none'] ?? $volumeConfig['none'];
                                            $tradingStatus = strtolower($symbol->trading_status ?? 'stop');
                                            $statusBadgeColors = [
                                                'start' => 'bg-green-100 text-green-800',
                                                'stop' => 'bg-red-100 text-red-800',
                                                'restart' => 'bg-yellow-100 text-yellow-800'
                                            ];
                                        @endphp
                                        <tr data-symbol="{{ $symbol->symbol }}" class="symbol-row">
                                            <td class="px-6 py-4 whitespace-nowrap">
                                                <div class="text-sm font-bold text-gray-900">{{ $symbol->symbol }}</div>
                                                @if($symbol->last_error)
                                                    <div class="text-xs text-red-600 mt-1">⚠ {{ Str::limit($symbol->last_error, 40) }}</div>
                                                @endif
                                            </td>
                                            <td class="px-6 py-4 whitespace-nowrap">
                                                <span class="stage-badge px-2 py-1 rounded text-xs font-semibold {{ $config['class'] }}">
                                                    {{ $config['label'] }}
                                                </span>
                                            </td>
                                            <td class="px-6 py-4">
                                                <div class="text-sm text-gray-900 status-message">{{ $symbol->message ?? 'Aguardando dados do EA' }}</div>
                                            </td>
                                            <td class="px-6 py-4 whitespace-nowrap">
                                                <span class="volume-signal px-2 py-1 rounded text-xs font-semibold {{ $volumeInfo['class'] }}">
                                                    {{ $volumeInfo['label'] }}
                                                </span>
                                            </td>
                                            <td class="px-6 py-4 whitespace-nowrap">
                                                <span class="trading-status-badge px-2 py-1 rounded text-xs font-semibold {{ $statusBadgeColors[$tradingStatus] ?? $statusBadgeColors['stop'] }}">
                                                    {{ strtoupper($tradingStatus) }}
                                                </span>
                                            </td>
                                            <td class="px-6 py-4 whitespace-nowrap">
                                                <div class="text-sm text-gray-500 updated-at">
                                                    @if($symbol->updated_at)
                                                        {{ $symbol->updated_at->diffForHumans() }}
                                                    @else
                                                        Nunca
                                                    @endif
                                                </div>
                                            </td>
                                            <td class="px-6 py-4 whitespace-nowrap text-sm font-medium">
                                                <a href="{{ route('robot.symbol', $symbol->symbol) }}" 
                                                   class="text-indigo-600 hover:text-indigo-900">
                                                    Ver Detalhes →
                                                </a>
                                            </td>
                                        </tr>
                                    @endforeach
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            @endif
        </div>
    </div>

    @push('scripts')
    <!-- DataTables CSS -->
    <link rel="stylesheet" href="https://cdn.datatables.net/1.13.7/css/jquery.dataTables.min.css">
    <link rel="stylesheet" href="https://cdn.datatables.net/responsive/2.5.0/css/responsive.dataTables.min.css">
    
    <!-- jQuery e DataTables JS -->
    <script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
    <script src="https://cdn.datatables.net/1.13.7/js/jquery.dataTables.min.js"></script>
    <script src="https://cdn.datatables.net/responsive/2.5.0/js/dataTables.responsive.min.js"></script>
    
    <script>
        // Inicializar DataTables
        let symbolsTable = $('#symbolsTable').DataTable({
            responsive: true,
            pageLength: 25,
            lengthMenu: [[10, 25, 50, 100, -1], [10, 25, 50, 100, "Todos"]],
            language: {
                url: 'https://cdn.datatables.net/plug-ins/1.13.7/i18n/pt-BR.json'
            },
            order: [[0, 'asc']],
            columnDefs: [
                { orderable: false, targets: [6] } // Coluna de Ações não ordenável
            ]
        });

        // Configuração de stages
        function getStageConfig(stage) {
            const configs = {
                'idle': { class: 'bg-gray-100 text-gray-800', label: 'Idle' },
                'scanning_htf': { class: 'bg-blue-100 text-blue-800', label: 'Scanning HTF' },
                'in_poi': { class: 'bg-yellow-100 text-yellow-800', label: 'In POI' },
                'checking_volume': { class: 'bg-purple-100 text-purple-800', label: 'Checking Volume' },
                'volume_ok': { class: 'bg-green-100 text-green-800', label: 'Volume OK' },
                'awaiting_choch': { class: 'bg-orange-100 text-orange-800', label: 'Aguardando CHoCH' },
                'awaiting_retest': { class: 'bg-indigo-100 text-indigo-800', label: 'Aguardando Reteste' },
                'entry_triggered': { class: 'bg-green-500 text-white', label: 'Entry Triggered' },
                'entry_blocked': { class: 'bg-yellow-500 text-white', label: 'Entry Bloqueada' },
                'entry_error': { class: 'bg-red-500 text-white', label: 'Erro na Entrada' },
                'trade_management': { class: 'bg-teal-100 text-teal-800', label: 'Trade Management' },
                'error': { class: 'bg-red-100 text-red-800', label: 'Error' },
                // Stages legados (compatibilidade)
                'waiting_choch': { class: 'bg-orange-100 text-orange-800', label: 'Aguardando CHoCH' },
                'choch_detected': { class: 'bg-orange-100 text-orange-800', label: 'CHoCH Detected' },
                'waiting_retest': { class: 'bg-indigo-100 text-indigo-800', label: 'Aguardando Reteste' }
            };
            return configs[stage] || configs['idle'];
        }

        function getVolumeConfig(signal) {
            const configs = {
                'divergence': { class: 'bg-blue-100 text-blue-800', label: 'Divergence' },
                'hvn': { class: 'bg-purple-100 text-purple-800', label: 'HVN' },
                'both': { class: 'bg-green-100 text-green-800', label: 'Both' },
                'none': { class: 'bg-gray-100 text-gray-800', label: 'None' }
            };
            return configs[signal] || configs['none'];
        }

        function formatTimeAgo(dateString) {
            if (!dateString) return 'Nunca';
            try {
                const date = new Date(dateString);
                const now = new Date();
                const diff = Math.floor((now - date) / 1000);
                
                if (diff < 60) return `${diff}s atrás`;
                if (diff < 3600) return `${Math.floor(diff / 60)}m atrás`;
                if (diff < 86400) return `${Math.floor(diff / 3600)}h atrás`;
                return date.toLocaleString('pt-BR');
            } catch (e) {
                return dateString;
            }
        }

        // Atualização AJAX dos dados da tabela
        function refreshSymbols() {
            fetch("{{ route('robot.symbols.json') }}", {
                method: 'GET',
                headers: {
                    'Accept': 'application/json',
                    'X-Requested-With': 'XMLHttpRequest',
                    'X-CSRF-TOKEN': document.querySelector('meta[name="csrf-token"]').content
                }
            })
            .then(response => {
                if (!response.ok) throw new Error('Network response was not ok');
                return response.json();
            })
            .then(data => {
                // Atualizar cada linha da tabela
                data.forEach(item => {
                    const row = document.querySelector(`tr[data-symbol="${item.symbol}"]`);
                    if (!row) return;

                    const stage = item.current_stage || 'idle';
                    const config = getStageConfig(stage);
                    const volumeConfig = getVolumeConfig(item.last_volume_signal);

                    // Atualizar badge de etapa
                    const stageBadge = row.querySelector('.stage-badge');
                    if (stageBadge) {
                        stageBadge.textContent = config.label;
                        stageBadge.className = `stage-badge px-2 py-1 rounded text-xs font-semibold ${config.class}`;
                    }

                    // Atualizar mensagem
                    const message = row.querySelector('.status-message');
                    if (message) message.textContent = item.message || 'Aguardando dados do EA';

                    // Atualizar volume
                    const volume = row.querySelector('.volume-signal');
                    if (volume) {
                        volume.textContent = volumeConfig.label;
                        volume.className = `volume-signal px-2 py-1 rounded text-xs font-semibold ${volumeConfig.class}`;
                    }

                    // Atualizar trading status
                    const statusBadge = row.querySelector('.trading-status-badge');
                    if (statusBadge) {
                        const status = item.trading_status || 'stop';
                        statusBadge.textContent = status.toUpperCase();
                        const statusColors = {
                            'start': 'bg-green-100 text-green-800',
                            'stop': 'bg-red-100 text-red-800',
                            'restart': 'bg-yellow-100 text-yellow-800'
                        };
                        statusBadge.className = `trading-status-badge px-2 py-1 rounded text-xs font-semibold ${statusColors[status] || statusColors['stop']}`;
                    }

                    // Atualizar timestamp
                    const updated = row.querySelector('.updated-at');
                    if (updated) updated.textContent = formatTimeAgo(item.updated_at);

                    // Atualizar erro se houver
                    const errorCell = row.querySelector('td:first-child');
                    if (errorCell) {
                        let errorDiv = errorCell.querySelector('.text-red-600');
                        if (item.last_error) {
                            if (!errorDiv) {
                                errorDiv = document.createElement('div');
                                errorDiv.className = 'text-xs text-red-600 mt-1';
                                errorCell.appendChild(errorDiv);
                            }
                            errorDiv.innerHTML = `⚠ ${item.last_error.substring(0, 40)}${item.last_error.length > 40 ? '...' : ''}`;
                        } else if (errorDiv) {
                            errorDiv.remove();
                        }
                    }
                });

                // Atualizar indicador de status
                const indicator = document.getElementById('status-indicator');
                if (indicator) {
                    indicator.classList.remove('bg-red-500', 'bg-yellow-500');
                    indicator.classList.add('bg-green-500');
                }
            })
            .catch(err => {
                console.error('Erro ao atualizar símbolos:', err);
                const indicator = document.getElementById('status-indicator');
                if (indicator) {
                    indicator.classList.remove('bg-green-500', 'bg-yellow-500');
                    indicator.classList.add('bg-red-500');
                }
            });
        }

        // Atualizar a cada 1000ms (1 segundo)
        setInterval(refreshSymbols, 1000);
        
        // Atualizar ao carregar
        refreshSymbols();
    </script>
    @endpush
</x-app-layout>
