<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            {{ __('Trades') }}
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-7xl mx-auto sm:px-6 lg:px-8">
            <!-- Filtros -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg mb-6">
                <div class="p-6">
                    <form method="GET" action="{{ route('trades.index') }}" class="grid grid-cols-1 md:grid-cols-5 gap-4">
                        <div>
                            <label class="block text-sm font-medium text-gray-700 mb-1">Data Início</label>
                            <input type="date" name="date_from" value="{{ request('date_from') }}" class="w-full rounded-md border-gray-300">
                        </div>
                        <div>
                            <label class="block text-sm font-medium text-gray-700 mb-1">Data Fim</label>
                            <input type="date" name="date_to" value="{{ request('date_to') }}" class="w-full rounded-md border-gray-300">
                        </div>
                        <div>
                            <label class="block text-sm font-medium text-gray-700 mb-1">Par</label>
                            <input type="text" name="symbol" value="{{ request('symbol') }}" placeholder="Ex: EURUSD" class="w-full rounded-md border-gray-300">
                        </div>
                        <div>
                            <label class="block text-sm font-medium text-gray-700 mb-1">Direção</label>
                            <select name="direction" class="w-full rounded-md border-gray-300">
                                <option value="">Todas</option>
                                <option value="buy" {{ request('direction') === 'buy' ? 'selected' : '' }}>Compra</option>
                                <option value="sell" {{ request('direction') === 'sell' ? 'selected' : '' }}>Venda</option>
                            </select>
                        </div>
                        <div>
                            <label class="block text-sm font-medium text-gray-700 mb-1">Volume Signal</label>
                            <select name="volume_signal" class="w-full rounded-md border-gray-300">
                                <option value="">Todos</option>
                                <option value="divergence" {{ request('volume_signal') === 'divergence' ? 'selected' : '' }}>Divergência</option>
                                <option value="hvn" {{ request('volume_signal') === 'hvn' ? 'selected' : '' }}>HVN</option>
                                <option value="both" {{ request('volume_signal') === 'both' ? 'selected' : '' }}>Ambos</option>
                            </select>
                        </div>
                        <div class="md:col-span-5">
                            <button type="submit" class="bg-blue-500 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded">
                                Filtrar
                            </button>
                            <a href="{{ route('trades.index') }}" class="bg-gray-500 hover:bg-gray-700 text-white font-bold py-2 px-4 rounded ml-2">
                                Limpar
                            </a>
                        </div>
                    </form>
                </div>
            </div>

            <!-- Tabela de trades -->
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                <div class="p-6">
                    <div class="overflow-x-auto">
                        <table class="min-w-full divide-y divide-gray-200">
                            <thead class="bg-gray-50">
                                <tr>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Data</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Ticket</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Par</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Direção</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Lote</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Entry</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Resultado</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">POI</th>
                                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Volume</th>
                                </tr>
                            </thead>
                            <tbody class="bg-white divide-y divide-gray-200">
                                @forelse($trades as $trade)
                                <tr class="hover:bg-gray-50 cursor-pointer" onclick="window.location='{{ route('trades.show', $trade) }}'">
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                                        {{ $trade->opened_at->format('d/m/Y H:i') }}
                                    </td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ $trade->ticket }}</td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ $trade->symbol }}</td>
                                    <td class="px-6 py-4 whitespace-nowrap">
                                        <span class="px-2 py-1 text-xs font-semibold rounded-full {{ $trade->direction === 'buy' ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800' }}">
                                            {{ strtoupper($trade->direction) }}
                                        </span>
                                    </td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ $trade->lot_size }}</td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ number_format($trade->entry_price, 5) }}</td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm {{ $trade->profit && $trade->profit > 0 ? 'text-green-600 font-semibold' : ($trade->profit ? 'text-red-600 font-semibold' : 'text-gray-500') }}">
                                        @if($trade->profit !== null)
                                            ${{ number_format($trade->profit, 2) }}
                                        @else
                                            <span class="text-blue-500">Aberto</span>
                                        @endif
                                    </td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ ucfirst($trade->poi_type) }}</td>
                                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">{{ ucfirst($trade->volume_signal ?? 'none') }}</td>
                                </tr>
                                @empty
                                <tr>
                                    <td colspan="9" class="px-6 py-4 text-center text-sm text-gray-500">Nenhum trade encontrado</td>
                                </tr>
                                @endforelse
                            </tbody>
                        </table>
                    </div>

                    <!-- Paginação -->
                    <div class="mt-4">
                        {{ $trades->links() }}
                    </div>
                </div>
            </div>
        </div>
    </div>
</x-app-layout>

