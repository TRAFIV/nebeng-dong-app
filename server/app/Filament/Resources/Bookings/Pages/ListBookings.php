<?php

namespace App\Filament\Resources\Bookings\Pages;

use App\Filament\Resources\Bookings\BookingResource;
use App\Models\Booking;
use Filament\Resources\Pages\ListRecords;
use Filament\Schemas\Components\Tabs\Tab;
use Illuminate\Database\Eloquent\Builder;

class ListBookings extends ListRecords
{
    protected static string $resource = BookingResource::class;

    public function getTabs(): array
    {
        // Angka dihitung saat tampil, supaya ikut berubah setelah Terima/Tolak.
        return [
            'semua' => Tab::make('Semua'),
            'menunggu' => Tab::make('Menunggu jawaban')
                ->badge(fn () => Booking::where('status', Booking::STATUS_WAITING)->count() ?: null)
                ->badgeColor('warning')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('status', Booking::STATUS_WAITING)),
            'diterima' => Tab::make('Diterima')
                ->modifyQueryUsing(fn (Builder $query) => $query
                    ->where('status', Booking::STATUS_ACCEPTED)
                    ->where('trip_status', Booking::TRIP_SCHEDULED)),
            'selesai' => Tab::make('Selesai')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('trip_status', Booking::TRIP_COMPLETED)),
            'batal' => Tab::make('Ditolak / batal')
                ->modifyQueryUsing(fn (Builder $query) => $query->whereIn('status', [Booking::STATUS_REJECTED, Booking::STATUS_CANCELLED])),
        ];
    }
}
