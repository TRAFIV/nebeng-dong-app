@php
    $base = $getStatePath();
@endphp

<div
    x-data="ndRoutePreview({
        coords: $wire.$entangle(@js("{$base}.route_coordinates")),
        distance: $wire.$entangle(@js("{$base}.route_distance_m")),
        duration: $wire.$entangle(@js("{$base}.route_duration_s")),
        oLat: $wire.$entangle(@js("{$base}.origin_lat")),
        oLng: $wire.$entangle(@js("{$base}.origin_lng")),
        dLat: $wire.$entangle(@js("{$base}.destination_lat")),
        dLng: $wire.$entangle(@js("{$base}.destination_lng")),
    })"
>
    <div class="nd-route-summary">
        <template x-if="km">
            <span class="nd-chip">🛣️ <span x-text="km"></span></span>
        </template>
        <template x-if="minutes">
            <span class="nd-chip">⏱️ <span x-text="minutes"></span></span>
        </template>
        <template x-if="!km">
            <span class="nd-map-hint">Jalur belum dihitung. Tekan "Hitung jalur", atau biarkan dihitung otomatis saat disimpan.</span>
        </template>
    </div>
    <div wire:ignore>
        <div x-ref="map" class="nd-map nd-map--tall" role="img" aria-label="Pratinjau jalur rute"></div>
    </div>
</div>
