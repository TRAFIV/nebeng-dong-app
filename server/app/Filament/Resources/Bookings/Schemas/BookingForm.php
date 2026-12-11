<?php

namespace App\Filament\Resources\Bookings\Schemas;

use App\Models\Booking;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

/**
 * Form detail pesanan admin. Perubahan status `waiting` → `accepted`/`rejected`
 * dilakukan lewat aksi tabel "Terima" / "Tolak" supaya pemeriksaan kuota
 * [Ride::seatsLeftOn] dan notifikasi selalu berjalan.
 */
class BookingForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('Detail pesanan')
                    ->columns(2)
                    ->schema([
                        Select::make('user_id')
                            ->label('Penumpang')
                            ->relationship('user', 'name')
                            ->disabled(),
                        Select::make('ride_id')
                            ->label('Rute')
                            ->relationship('ride', 'origin_label')
                            ->disabled(),
                        DatePicker::make('trip_date')
                            ->label('Tanggal berangkat')
                            ->disabled(),
                        TextInput::make('seats')
                            ->label('Jumlah kursi')
                            ->integer()
                            ->disabled(),
                        TextInput::make('pickup_location')
                            ->label('Titik jemput')
                            ->disabled()
                            ->columnSpanFull(),
                        Textarea::make('note')
                            ->label('Catatan')
                            ->disabled()
                            ->columnSpanFull(),
                    ]),
                Section::make('Status dan tautan antarmodul')
                    ->columns(2)
                    ->schema([
                        Select::make('status')
                            ->label('Status pesanan')
                            ->options([
                                Booking::STATUS_WAITING => 'Menunggu',
                                Booking::STATUS_ACCEPTED => 'Diterima',
                                Booking::STATUS_REJECTED => 'Ditolak',
                                Booking::STATUS_CANCELLED => 'Dibatalkan',
                            ])
                            ->disabled()
                            ->helperText('Gunakan tombol Terima / Tolak di daftar pesanan.'),
                        Select::make('trip_status')
                            ->label('Status perjalanan')
                            ->options([
                                Booking::TRIP_SCHEDULED => 'Dijadwalkan',
                                Booking::TRIP_COMPLETED => 'Selesai',
                            ])
                            ->required(),
                        TextInput::make('cost_share_id')
                            ->label('ID Ongkos (opsional)')
                            ->integer()
                            ->nullable(),
                        TextInput::make('trip_id')
                            ->label('ID Perjalanan / Rating (opsional)')
                            ->integer()
                            ->nullable(),
                    ]),
            ]);
    }
}
