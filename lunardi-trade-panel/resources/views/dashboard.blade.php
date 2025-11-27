<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            {{ __('Dashboard') }}
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            <!-- Cards de estatísticas -->
            <div class="flex flex-wrap gap-4 mb-6">
                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg flex-1 min-w-[200px]">
                    <div class="p-6">
                        <div class="text-sm font-medium text-gray-500">PnL Total</div>
                        <div class="mt-2 text-2xl font-semibold {{ $totalPnL >= 0 ? 'text-green-600' : 'text-red-600' }}">
                            ${{ number_format($totalPnL, 2) }}
                        </div>
                    </div>
                </div>

                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg flex-1 min-w-[200px]">
                    <div class="p-6">
                        <div class="text-sm font-medium text-gray-500">PnL Hoje</div>
                        <div class="mt-2 text-2xl font-semibold {{ $todayPnL >= 0 ? 'text-green-600' : 'text-red-600' }}">
                            ${{ number_format($todayPnL, 2) }}
                        </div>
                    </div>
                </div>

                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg flex-1 min-w-[200px]">
                    <div class="p-6">
                        <div class="text-sm font-medium text-gray-500">Win Rate</div>
                        <div class="mt-2 text-2xl font-semibold text-gray-900">
                            {{ $winRate }}%
                        </div>
                    </div>
                </div>

                <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg flex-1 min-w-[200px]">
                    <div class="p-6">
                        <div class="text-sm font-medium text-gray-500">Total de Trades</div>
                        <div class="mt-2 text-2xl font-semibold text-gray-900">
                            {{ $totalTrades }}
                        </div>
                        <div class="text-sm text-gray-500 mt-1">Hoje: {{ $todayTrades }}</div>
                    </div>
                </div>
            </div>

            <!-- Gráfico de PnL -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <h3 class="text-lg font-semibold mb-4">PnL Últimos 30 Dias</h3>
                    <div class="relative" style="height: 400px;">
                        <canvas id="pnlChart"></canvas>
                    </div>
                </div>
            </div>

            <!-- Últimos trades -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                <div class="p-6">
                    <h3 class="text-lg font-semibold mb-4">Últimos Trades</h3>
                    <div class="overflow-x-auto">
                        <table class="min-w-full divide-y divide-gray-200">
                            <thead class="bg-gray-50">
                                <tr>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Data</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Par</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Direção</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Resultado</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">POI</th>
                                </tr>
                            </thead>
                            <tbody class="bg-white divide-y divide-gray-200">
                                @forelse($recentTrades as $trade)
                                <tr>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                                        {{ $trade->opened_at->format('d/m/Y H:i') }}
                                    </td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ $trade->symbol }}</td>
                                    <td class="px-6 py-4 whitespace-nowrap">
                                        <span class="px-2 py-1 text-xs font-semibold rounded-full {{ $trade->direction === 'buy' ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800' }}">
                                            {{ strtoupper($trade->direction) }}
                                        </span>
                                    </td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm {{ $trade->profit && $trade->profit > 0 ? 'text-green-600' : ($trade->profit ? 'text-red-600' : 'text-gray-500') }}">
                                        @if($trade->profit !== null)
                                            ${{ number_format($trade->profit, 2) }}
                                        @else
                                            Aberto
                                        @endif
                                    </td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ ucfirst($trade->poi_type) }}</td>
                                </tr>
                                @empty
                                <tr>
                                    <td colspan="5" class="px-6 py-4 text-center text-sm text-gray-500">Nenhum trade encontrado</td>
                                </tr>
                                @endforelse
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    </div>

    @push('scripts')
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <script>
        const ctx = document.getElementById('pnlChart').getContext('2d');
        const pnlData = @json($pnlByDay);
        
        new Chart(ctx, {
            type: 'line',
            data: {
                labels: pnlData.map(item => new Date(item.date).toLocaleDateString('pt-BR')),
                datasets: [{
                    label: 'PnL',
                    data: pnlData.map(item => parseFloat(item.total_profit)),
                    borderColor: 'rgb(59, 130, 246)',
                    backgroundColor: 'rgba(59, 130, 246, 0.1)',
                    tension: 0.1
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        display: true
                    }
                },
                scales: {
                    y: {
                        beginAtZero: false
                    }
                }
            }
        });
    </script>
    @endpush
</x-app-layout>
