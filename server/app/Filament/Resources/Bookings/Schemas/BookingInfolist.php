<?php

namespace App\Filament\Resources\Bookings\Schemas;

use App\Models\Booking;
use Filament\Infolists\Components\TextEntry;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;

/**
 * Detail pesanan untuk admin, hanya-baca. Status berubah lewat tombol
 * "Terima" / "Tolak" supaya cek kuota dan notifikasi selalu berjalan;
 * perjalanan dan ongkosnya tersambung sendiri (BookingTripRecords).
 */
class BookingInfolist
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('Penumpang')
                    ->icon(Heroicon::OutlinedUser)
                    ->columns(2)
                    ->columnSpanFull()
                    ->schema([
                        TextEntry::make('user.name')->label('Nama'),
                        TextEntry::make('seats')->label('Kursi')->suffix(' kursi'),
                        TextEntry::make('pickup_location')
                            ->label('Titik jemput')
                            ->icon(Heroicon::OutlinedMapPin)
                            ->url(fn (Booking $record) => $record->pickup_lat === null || $record->pickup_lng === null
                                ? null
                                : "https://www.openstreetmap.org/?mlat={$record->pickup_lat}&mlon={$record->pickup_lng}#map=17/{$record->pickup_lat}/{$record->pickup_lng}")
                            ->openUrlInNewTab()
                            ->columnSpanFull(),
                        TextEntry::make('note')->label('Catatan')->placeholder('Tidak ada catatan')->columnSpanFull(),
                    ]),
                Section::make('Tebengan')
                    ->icon(Heroicon::OutlinedMap)
                    ->columns(2)
                    ->columnSpanFull()
                    ->schema([
                        TextEntry::make('origin')->label('Asal'),
                        TextEntry::make('destination')->label('Tujuan'),
                        TextEntry::make('trip_date')
                            ->label('Berangkat')
                            ->formatStateUsing(fn (Booking $record) => $record->trip_date->translatedFormat('l, d F Y').' jam '.$record->departure_time),
                        TextEntry::make('driver_name')->label('Pengemudi'),
                        TextEntry::make('fare_per_person')
                            ->label('Ongkos per orang')
                            ->formatStateUsing(fn (int $state) => $state === 0 ? 'Belum diatur' : 'Rp'.number_format($state, 0, ',', '.')),
                        TextEntry::make('created_at')->label('Diajukan')->dateTime('d M Y H.i'),
                    ]),
            ]);
    }
}
