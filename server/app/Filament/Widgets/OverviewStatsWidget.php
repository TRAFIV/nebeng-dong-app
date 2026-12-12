<?php

namespace App\Filament\Widgets;

use App\Filament\Resources\CostShares\CostShareResource;
use App\Filament\Resources\Drivers\DriverResource;
use App\Filament\Resources\Rides\RideResource;
use App\Models\CostShare;
use App\Models\Driver;
use App\Models\Ride;
use Filament\Support\Icons\Heroicon;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class OverviewStatsWidget extends StatsOverviewWidget
{
    protected static ?int $sort = 2;

    // Langsung tampil, tanpa kerangka loading: datanya kecil.
    protected static bool $isLazy = false;

    protected ?string $heading = 'Ringkasan';

    protected function getStats(): array
    {
        $activeRides = Ride::where('is_active', true)->count();
        $hiddenRides = Ride::where('is_active', false)->count();
        $motors = Driver::where('vehicle_type', Driver::VEHICLE_MOTOR)->count();
        $drivers = Driver::count();
        $paidThisMonth = CostShare::where('payment_status', CostShare::PAYMENT_CONFIRMED)
            ->where('confirmed_at', '>=', now()->startOfMonth())
            ->sum('fare_per_person');

        return [
            Stat::make('Rute tampil di aplikasi', $activeRides)
                ->description($hiddenRides > 0 ? "{$hiddenRides} disembunyikan" : 'Semua rute tampil')
                ->icon(Heroicon::OutlinedMap)
                ->url(RideResource::getUrl('index')),
            Stat::make('Pengemudi', $drivers)
                ->description(($drivers - $motors).' mobil, '.$motors.' motor')
                ->icon(Heroicon::OutlinedUserGroup)
                ->url(DriverResource::getUrl('index')),
            Stat::make('Ongkos lunas bulan ini', 'Rp'.number_format((int) $paidThisMonth, 0, ',', '.'))
                ->description('Dari pembayaran yang sudah dikonfirmasi')
                ->icon(Heroicon::OutlinedBanknotes)
                ->url(CostShareResource::getUrl('index', ['activeTab' => 'lunas'])),
        ];
    }
}
