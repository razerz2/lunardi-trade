<x-app-layout>
    <x-slot name="header">
        <h2 class="font-semibold text-xl text-gray-800 leading-tight">
            {{ __('Detalhes do Trade') }}
        </h2>
    </x-slot>

    <div class="py-12">
        <div class="max-w-4xl mx-auto sm:px-6 lg:px-8">
            <div class="bg-white overflow-hidden shadow-sm sm:rounded-lg">
                <div class="p-6">
                    <div class="mb-4">
                        <a href="{{ route('trades.index') }}" class="text-blue-500 hover:text-blue-700">← Voltar para lista</a>
                    </div>

                    <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
                        <div>
                            <h3 class="text-lg font-semibold mb-4">Informações Básicas</h3>
                            <dl class="space-y-3">
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Ticket</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->ticket }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Par</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->symbol }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Direção</dt>
                                    <dd class="mt-1">
                                        <span class="px-2 py-1 text-xs font-semibold rounded-full {{ $trade->direction === 'buy' ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800' }}">
                                            {{ strtoupper($trade->direction) }}
                                        </span>
                                    </dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Lote</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->lot_size }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Status</dt>
                                    <dd class="mt-1">
                                        @if($trade->isClosed())
                                            <span class="px-2 py-1 text-xs font-semibold rounded-full bg-gray-100 text-gray-800">
                                                Fechado
                                            </span>
                                        @else
                                            <span class="px-2 py-1 text-xs font-semibold rounded-full bg-blue-100 text-blue-800">
                                                Aberto
                                            </span>
                                        @endif
                                    </dd>
                                </div>
                            </dl>
                        </div>

                        <div>
                            <h3 class="text-lg font-semibold mb-4">Preços</h3>
                            <dl class="space-y-3">
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Entry Price</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ number_format($trade->entry_price, 5) }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Stop Loss</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ number_format($trade->stop_loss, 5) }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Take Profit</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ number_format($trade->take_profit, 5) }}</dd>
                                </div>
                                @if($trade->exit_price)
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Exit Price</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ number_format($trade->exit_price, 5) }}</dd>
                                </div>
                                @endif
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Profit/Loss</dt>
                                    <dd class="mt-1 text-sm font-semibold {{ $trade->profit && $trade->profit > 0 ? 'text-green-600' : ($trade->profit ? 'text-red-600' : 'text-gray-500') }}">
                                        @if($trade->profit !== null)
                                            ${{ number_format($trade->profit, 2) }}
                                        @else
                                            N/A
                                        @endif
                                    </dd>
                                </div>
                            </dl>
                        </div>

                        <div>
                            <h3 class="text-lg font-semibold mb-4">Estratégia</h3>
                            <dl class="space-y-3">
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">HTF Timeframe</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->htf_timeframe }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">LTF Timeframe</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->ltf_timeframe }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">POI Type</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ ucfirst($trade->poi_type) }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Volume Signal</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ ucfirst($trade->volume_signal ?? 'none') }}</dd>
                                </div>
                            </dl>
                        </div>

                        <div>
                            <h3 class="text-lg font-semibold mb-4">Timing</h3>
                            <dl class="space-y-3">
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Aberto em</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->opened_at->format('d/m/Y H:i:s') }}</dd>
                                </div>
                                @if($trade->closed_at)
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Fechado em</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->closed_at->format('d/m/Y H:i:s') }}</dd>
                                </div>
                                <div>
                                    <dt class="text-sm font-medium text-gray-500">Duração</dt>
                                    <dd class="mt-1 text-sm text-gray-900">{{ $trade->opened_at->diffForHumans($trade->closed_at, true) }}</dd>
                                </div>
                                @endif
                            </dl>
                        </div>
                    </div>

                    @if($trade->setup_description)
                    <div class="mt-6">
                        <h3 class="text-lg font-semibold mb-2">Descrição do Setup</h3>
                        <p class="text-sm text-gray-700 bg-gray-50 p-4 rounded">{{ $trade->setup_description }}</p>
                    </div>
                    @endif
                </div>
            </div>
        </div>
    </div>
</x-app-layout>

