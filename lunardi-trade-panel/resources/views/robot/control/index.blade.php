<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            {{ __('Controle do Robô') }}
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            @if(session('success'))
            <div class="mb-4 bg-green-100 border border-green-400 text-green-700 px-4 py-3 rounded">
                {{ session('success') }}
            </div>
            @endif

            @if(session('error'))
            <div class="mb-4 bg-red-100 border border-red-400 text-red-700 px-4 py-3 rounded">
                {{ session('error') }}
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

            <!-- SEÇÃO 1: Seleção de Ativo para Ativar -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <h3 class="text-lg font-semibold text-gray-900 mb-4">Ativar Robô em um Ativo</h3>
                    
                    <div class="flex flex-col md:flex-row gap-4 items-end">
                        <div class="flex-1">
                            <label for="symbolSelect" class="block text-sm font-medium text-gray-700 mb-2">
                                Selecione um ativo disponível
                            </label>
                            <select id="symbolSelect" 
                                    class="w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500">
                                <option value="">-- Selecione um ativo --</option>
                                @foreach($availableSymbols as $symbol)
                                    <option value="{{ $symbol }}" 
                                            data-running="{{ in_array($symbol, $runningSymbols) ? 'true' : 'false' }}">
                                        {{ $symbol }}
                                        @if(in_array($symbol, $runningSymbols))
                                            (Já em execução)
                                        @endif
                                    </option>
                                @endforeach
                            </select>
                        </div>
                        
                        <div>
                            <form id="activateForm" method="POST" action="">
                                @csrf
                                <button id="activateRobotBtn" 
                                        type="submit"
                                        disabled
                                        class="bg-blue-600 hover:bg-blue-700 disabled:bg-gray-400 disabled:cursor-not-allowed text-white font-semibold py-2 px-6 rounded-lg transition duration-150">
                                    🚀 Ativar robô neste ativo
                                </button>
                            </form>
                        </div>
                    </div>

                    <div id="symbolAlert" class="mt-3 hidden">
                        <div class="bg-yellow-50 border border-yellow-200 text-yellow-800 px-4 py-3 rounded">
                            <strong>⚠ Atenção:</strong> Este ativo já está em execução. Não é possível ativá-lo novamente.
                        </div>
                    </div>
                </div>
            </div>

            <!-- SEÇÃO 2: Ativos em Execução -->
            <div class="mb-4">
                <div class="flex flex-col md:flex-row md:items-center md:justify-between mb-4">
                    <div>
                        <h3 class="text-lg font-semibold text-gray-900 mb-2">Ativos em Execução</h3>
                        <div class="text-sm text-gray-600">
                            <span class="inline-block w-2 h-2 bg-green-500 rounded-full animate-pulse mr-2" id="status-indicator"></span>
                            Atualização automática em tempo real (1s)
                        </div>
                    </div>
                    <div class="mt-4 md:mt-0 md:ml-4">
                        <label for="symbolFilter" class="block text-sm font-medium text-gray-700 mb-2">
                            🔍 Filtrar ativos
                        </label>
                        <input type="text" 
                               id="symbolFilter" 
                               placeholder="Digite o nome do ativo (ex: EURUSD, XAUUSD...)"
                               class="w-full md:w-64 rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500">
                    </div>
                </div>
            </div>

            @if($symbols->isEmpty())
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                    <div class="p-6 text-center py-8 text-gray-500">
                        <p>Nenhum ativo em execução no momento.</p>
                        <p class="text-sm mt-2">Selecione um ativo acima para iniciar o robô.</p>
                    </div>
                </div>
            @else
                <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6" id="symbols-container">
                    @foreach($symbols as $symbol)
                        @php
                            $stage = $symbol->current_stage ?? 'idle';
                            $tradingStatus = strtolower($symbol->trading_status ?? 'stop');
                            $stageConfig = [
                                'idle' => ['class' => 'bg-gray-100 text-gray-800 border-gray-300', 'icon' => '⏸', 'color' => 'gray'],
                                'scanning_htf' => ['class' => 'bg-blue-100 text-blue-800 border-blue-300', 'icon' => '🔍', 'color' => 'blue'],
                                'in_poi' => ['class' => 'bg-yellow-100 text-yellow-800 border-yellow-300', 'icon' => '📍', 'color' => 'yellow'],
                                'checking_volume' => ['class' => 'bg-purple-100 text-purple-800 border-purple-300', 'icon' => '📊', 'color' => 'purple'],
                                'volume_ok' => ['class' => 'bg-green-100 text-green-800 border-green-300', 'icon' => '✅', 'color' => 'green'],
                                'choch_detected' => ['class' => 'bg-orange-100 text-orange-800 border-orange-300', 'icon' => '🔄', 'color' => 'orange'],
                                'waiting_retest' => ['class' => 'bg-indigo-100 text-indigo-800 border-indigo-300', 'icon' => '⏳', 'color' => 'indigo'],
                                'entry_triggered' => ['class' => 'bg-green-500 text-white border-green-600', 'icon' => '🚀', 'color' => 'green'],
                                'trade_management' => ['class' => 'bg-teal-100 text-teal-800 border-teal-300', 'icon' => '💼', 'color' => 'teal'],
                                'error' => ['class' => 'bg-red-100 text-red-800 border-red-300', 'icon' => '⚠️', 'color' => 'red']
                            ];
                            $config = $stageConfig[$stage] ?? $stageConfig['idle'];
                            $volumeConfig = [
                                'divergence' => ['class' => 'bg-blue-100 text-blue-800', 'label' => 'Divergence'],
                                'hvn' => ['class' => 'bg-purple-100 text-purple-800', 'label' => 'HVN'],
                                'both' => ['class' => 'bg-green-100 text-green-800', 'label' => 'Both'],
                                'none' => ['class' => 'bg-gray-100 text-gray-800', 'label' => 'None']
                            ];
                            $volumeInfo = $volumeConfig[$symbol->last_volume_signal ?? 'none'] ?? $volumeConfig['none'];
                        @endphp
                        
                        <div class="symbol-card bg-white border-2 {{ $config['class'] }} rounded-lg p-6 hover:shadow-xl transition-all duration-200" 
                             data-symbol="{{ $symbol->symbol }}">
                            <div class="flex items-center justify-between mb-4">
                                <div class="flex items-center space-x-3">
                                    <span class="text-3xl">{{ $config['icon'] }}</span>
                                    <h4 class="text-2xl font-bold text-gray-900">{{ $symbol->symbol }}</h4>
                                </div>
                            </div>
                            
                            <div class="mb-3">
                                <span class="stage-badge px-3 py-1 rounded-full text-sm font-semibold {{ $config['class'] }}">
                                    {{ str_replace('_', ' ', ucwords($stage, '_')) }}
                                </span>
                            </div>
                            
                            <p class="status-message text-sm text-gray-700 mb-3 min-h-[2.5rem]">
                                {{ $symbol->message ?? 'Aguardando dados do EA' }}
                            </p>
                            
                            <div class="space-y-2 mb-4">
                                <div class="flex items-center justify-between text-sm">
                                    <span class="text-gray-600">Volume:</span>
                                    <span class="volume-signal px-2 py-1 rounded text-xs font-semibold {{ $volumeInfo['class'] }}">
                                        {{ $volumeInfo['label'] }}
                                    </span>
                                </div>
                                
                                <div class="flex items-center justify-between text-sm">
                                    <span class="text-gray-600">Status:</span>
                                    <span class="trading-status-badge px-2 py-1 rounded text-xs font-semibold 
                                        @if($tradingStatus === 'start') bg-green-100 text-green-800
                                        @elseif($tradingStatus === 'stop') bg-red-100 text-red-800
                                        @else bg-yellow-100 text-yellow-800
                                        @endif">
                                        {{ strtoupper($tradingStatus) }}
                                    </span>
                                </div>
                                
                                <div class="flex items-center justify-between text-sm">
                                    <span class="text-gray-600">Atualizado:</span>
                                    <span class="updated-at text-xs text-gray-500">
                                        @if($symbol->status_updated_at)
                                            {{ \Carbon\Carbon::parse($symbol->status_updated_at)->diffForHumans() }}
                                        @else
                                            Nunca
                                        @endif
                                    </span>
                                </div>
                            </div>
                            
                            <!-- Botões de Controle -->
                            <div class="flex gap-2 mb-3">
                                <form method="POST" action="{{ route('robot.symbol.start', $symbol->symbol) }}" class="flex-1 control-form" data-symbol="{{ $symbol->symbol }}">
                                    @csrf
                                    <button type="submit" 
                                            class="w-full bg-green-500 hover:bg-green-600 text-white text-xs font-semibold py-2 px-3 rounded transition duration-150 {{ $tradingStatus === 'start' ? 'opacity-75' : '' }}"
                                            title="Iniciar">
                                        ▶ Start
                                    </button>
                                </form>
                                <form method="POST" action="{{ route('robot.symbol.stop', $symbol->symbol) }}" class="flex-1 control-form" data-symbol="{{ $symbol->symbol }}">
                                    @csrf
                                    <button type="submit" 
                                            class="w-full bg-red-500 hover:bg-red-600 text-white text-xs font-semibold py-2 px-3 rounded transition duration-150 {{ $tradingStatus === 'stop' ? 'opacity-75' : '' }}"
                                            title="Parar">
                                        ⏸ Stop
                                    </button>
                                </form>
                                <form method="POST" action="{{ route('robot.symbol.restart', $symbol->symbol) }}" class="flex-1 control-form" data-symbol="{{ $symbol->symbol }}">
                                    @csrf
                                    <button type="submit" 
                                            class="w-full bg-yellow-500 hover:bg-yellow-600 text-white text-xs font-semibold py-2 px-3 rounded transition duration-150 {{ $tradingStatus === 'restart' ? 'opacity-75' : '' }}"
                                            title="Reiniciar">
                                        🔄 Restart
                                    </button>
                                </form>
                            </div>
                            
                            <a href="{{ route('robot.symbol', $symbol->symbol) }}" 
                               class="block w-full text-center bg-gray-800 hover:bg-gray-900 text-white font-semibold py-2 px-4 rounded-lg transition duration-150 text-sm">
                                Ver Detalhes →
                            </a>
                        </div>
                    @endforeach
                </div>
            @endif
        </div>
    </div>

    @push('scripts')
    <script>
        // Configuração de stages
        function getStageConfig(stage) {
            const configs = {
                'idle': { class: 'bg-gray-100 text-gray-800 border-gray-300', icon: '⏸' },
                'scanning_htf': { class: 'bg-blue-100 text-blue-800 border-blue-300', icon: '🔍' },
                'in_poi': { class: 'bg-yellow-100 text-yellow-800 border-yellow-300', icon: '📍' },
                'checking_volume': { class: 'bg-purple-100 text-purple-800 border-purple-300', icon: '📊' },
                'volume_ok': { class: 'bg-green-100 text-green-800 border-green-300', icon: '✅' },
                'awaiting_choch': { class: 'bg-orange-100 text-orange-800 border-orange-300', icon: '⏳' },
                'awaiting_retest': { class: 'bg-indigo-100 text-indigo-800 border-indigo-300', icon: '🔄' },
                'entry_triggered': { class: 'bg-green-500 text-white border-green-600', icon: '🚀' },
                'entry_blocked': { class: 'bg-yellow-500 text-white border-yellow-600', icon: '🚫' },
                'entry_error': { class: 'bg-red-500 text-white border-red-600', icon: '❌' },
                'trade_management': { class: 'bg-teal-100 text-teal-800 border-teal-300', icon: '💼' },
                'error': { class: 'bg-red-100 text-red-800 border-red-300', icon: '⚠️' },
                // Stages legados (compatibilidade)
                'waiting_choch': { class: 'bg-orange-100 text-orange-800 border-orange-300', icon: '⏳' },
                'choch_detected': { class: 'bg-orange-100 text-orange-800 border-orange-300', icon: '🔄' },
                'waiting_retest': { class: 'bg-indigo-100 text-indigo-800 border-indigo-300', icon: '⏳' }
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

        // Seleção de ativo para ativação
        const symbolSelect = document.getElementById('symbolSelect');
        const activateBtn = document.getElementById('activateRobotBtn');
        const activateForm = document.getElementById('activateForm');
        const symbolAlert = document.getElementById('symbolAlert');
        const runningSymbols = @json($runningSymbols);

        symbolSelect.addEventListener('change', function() {
            const selectedSymbol = this.value;
            const isRunning = runningSymbols.includes(selectedSymbol);
            const option = this.options[this.selectedIndex];
            const isRunningAttr = option.getAttribute('data-running') === 'true';

            if (!selectedSymbol) {
                activateBtn.disabled = true;
                symbolAlert.classList.add('hidden');
                return;
            }

            if (isRunning || isRunningAttr) {
                activateBtn.disabled = true;
                symbolAlert.classList.remove('hidden');
            } else {
                activateBtn.disabled = false;
                symbolAlert.classList.add('hidden');
                activateForm.action = `{{ url('/robot/symbol') }}/${selectedSymbol}/start`;
            }
        });

        // Atualização AJAX dos cards
        function refreshSymbols() {
            fetch("{{ route('robot.control.status.json') }}", {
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
                data.forEach(item => {
                    const card = document.querySelector(`.symbol-card[data-symbol="${item.symbol}"]`);
                    if (!card) return;

                    const stage = item.stage || 'idle';
                    const config = getStageConfig(stage);
                    const volumeConfig = getVolumeConfig(item.volume);

                    // Atualizar card border e classes
                    card.className = `symbol-card bg-white border-2 ${config.class} rounded-lg p-6 hover:shadow-xl transition-all duration-200`;

                    // Atualizar ícone
                    const iconEl = card.querySelector('.text-3xl');
                    if (iconEl) iconEl.textContent = config.icon;

                    // Atualizar stage badge
                    const badge = card.querySelector('.stage-badge');
                    if (badge) {
                        badge.textContent = stage.split('_').map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
                        badge.className = `stage-badge px-3 py-1 rounded-full text-sm font-semibold ${config.class}`;
                    }

                    // Atualizar mensagem
                    const message = card.querySelector('.status-message');
                    if (message) message.textContent = item.message || 'Aguardando dados do EA';

                    // Atualizar volume
                    const volume = card.querySelector('.volume-signal');
                    if (volume) {
                        volume.textContent = volumeConfig.label;
                        volume.className = `volume-signal px-2 py-1 rounded text-xs font-semibold ${volumeConfig.class}`;
                    }

                    // Atualizar trading status
                    const statusBadge = card.querySelector('.trading-status-badge');
                    if (statusBadge) {
                        const status = item.trading_status || 'stop';
                        statusBadge.textContent = status.toUpperCase();
                        if (status === 'start') {
                            statusBadge.className = 'trading-status-badge px-2 py-1 rounded text-xs font-semibold bg-green-100 text-green-800';
                        } else if (status === 'stop') {
                            statusBadge.className = 'trading-status-badge px-2 py-1 rounded text-xs font-semibold bg-red-100 text-red-800';
                        } else {
                            statusBadge.className = 'trading-status-badge px-2 py-1 rounded text-xs font-semibold bg-yellow-100 text-yellow-800';
                        }
                    }

                    // Atualizar timestamp
                    const updated = card.querySelector('.updated-at');
                    if (updated) updated.textContent = formatTimeAgo(item.updated_at);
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

        // Interceptar formulários de controle para fazer requisições AJAX
        document.querySelectorAll('.control-form').forEach(form => {
            form.addEventListener('submit', function(e) {
                e.preventDefault();
                
                const formData = new FormData(this);
                const symbol = this.dataset.symbol;
                
                fetch(this.action, {
                    method: 'POST',
                    headers: {
                        'Accept': 'application/json',
                        'X-Requested-With': 'XMLHttpRequest',
                        'X-CSRF-TOKEN': document.querySelector('meta[name="csrf-token"]').content
                    },
                    body: formData
                })
                .then(response => response.json())
                .then(data => {
                    if (data.success) {
                        // Atualizar imediatamente após mudança
                        refreshSymbols();
                        // Recarregar página após 1 segundo para atualizar lista de runningSymbols
                        setTimeout(() => {
                            window.location.reload();
                        }, 1000);
                    } else {
                        alert(data.error || 'Erro ao atualizar controle');
                    }
                })
                .catch(err => {
                    console.error('Erro ao atualizar controle:', err);
                    alert('Erro ao atualizar controle. Tente novamente.');
                });
            });
        });

        // Filtro de símbolos em tempo real
        const symbolFilter = document.getElementById('symbolFilter');
        const symbolsContainer = document.getElementById('symbols-container');
        
        symbolFilter.addEventListener('input', function() {
            const filterValue = this.value.toLowerCase().trim();
            const cards = symbolsContainer.querySelectorAll('.symbol-card');
            
            if (filterValue === '') {
                // Se o filtro estiver vazio, mostrar todos os cards
                cards.forEach(card => {
                    card.style.display = '';
                });
            } else {
                // Filtrar cards pelo nome do símbolo
                cards.forEach(card => {
                    const symbol = card.dataset.symbol.toLowerCase();
                    if (symbol.includes(filterValue)) {
                        card.style.display = '';
                    } else {
                        card.style.display = 'none';
                    }
                });
            }
            
            // Atualizar contador de resultados
            const visibleCount = Array.from(cards).filter(card => card.style.display !== 'none').length;
            updateFilterCounter(visibleCount, cards.length);
        });
        
        // Função para atualizar contador de resultados
        function updateFilterCounter(visible, total) {
            let counter = document.getElementById('filter-counter');
            if (!counter) {
                counter = document.createElement('div');
                counter.id = 'filter-counter';
                counter.className = 'text-sm text-gray-600 mt-2';
                symbolFilter.parentElement.appendChild(counter);
            }
            
            if (symbolFilter.value.trim() !== '') {
                counter.textContent = `Mostrando ${visible} de ${total} ativo(s)`;
                counter.style.display = 'block';
            } else {
                counter.style.display = 'none';
            }
        }

        // Atualizar a cada 1000ms (1 segundo)
        setInterval(refreshSymbols, 1000);
        
        // Atualizar ao carregar
        refreshSymbols();
    </script>
    @endpush
</x-app-layout>

