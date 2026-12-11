@php
    $base = $getStatePath();
    $field = fn (string $name) => "{$base}.{$prefix}_{$name}";
@endphp

<div
    x-data="ndLocationPicker({
        lat: $wire.$entangle(@js($field('lat'))),
        lng: $wire.$entangle(@js($field('lng'))),
        label: $wire.$entangle(@js($field('label'))),
        address: $wire.$entangle(@js($field('address'))),
        color: @js($color),
    })"
>
    <div class="nd-map-search">
        <x-filament::input.wrapper :prefix-icon="\Filament\Support\Icons\Heroicon::MagnifyingGlass">
            <x-filament::input
                type="search"
                x-model="query"
                x-on:input="search()"
                x-on:keydown.escape="results = []"
                :placeholder="$placeholder"
                autocomplete="off"
                aria-label="{{ $placeholder }}"
            />
        </x-filament::input.wrapper>
        <div class="nd-map-search__results" x-show="results.length" x-cloak role="listbox">
            <template x-for="place in results" :key="place.lat + ',' + place.lng">
                <button type="button" role="option" x-on:click="choose(place)">
                    <strong x-text="place.label"></strong>
                    <span class="nd-map-hint" x-show="place.address" x-text="' — ' + place.address"></span>
                </button>
            </template>
        </div>
    </div>

    <div wire:ignore class="mt-3">
        <div x-ref="map" class="nd-map" role="application" aria-label="Peta {{ $title }}"></div>
    </div>
    <p class="nd-map-hint" x-show="!error">
        Cari tempat di atas, atau klik peta. Pin bisa digeser supaya pas.
    </p>
    <p class="nd-map-hint" style="color: var(--color-danger-600)" x-show="error" x-text="error"></p>
</div>
