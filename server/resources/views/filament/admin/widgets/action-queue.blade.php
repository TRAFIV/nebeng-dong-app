@php($items = $this->items())

<x-filament-widgets::widget>
    <x-filament::section
        heading="Perlu ditindak"
        :icon="\Filament\Support\Icons\Heroicon::OutlinedBellAlert"
    >
        @if ($items === [])
            <div class="nd-queue__done">
                <img src="{{ asset('nebeng-admin/si-titik.svg') }}" alt="">
                <div>
                    <p class="nd-queue__title">Semua beres 🎉</p>
                    <p class="nd-queue__hint">Tidak ada pembayaran atau perjalanan yang menunggu.</p>
                </div>
            </div>
        @else
            <div class="nd-queue">
                @foreach ($items as $item)
                    <div class="nd-queue__item">
                        <span class="nd-queue__icon" aria-hidden="true">{{ $item['icon'] }}</span>
                        <div class="nd-queue__text">
                            <p class="nd-queue__title">{{ $item['title'] }}</p>
                            <p class="nd-queue__hint">{{ $item['hint'] }}</p>
                        </div>
                        <x-filament::button tag="a" :href="$item['url']" size="sm">
                            {{ $item['action'] }}
                        </x-filament::button>
                    </div>
                @endforeach
            </div>
        @endif
    </x-filament::section>
</x-filament-widgets::widget>
