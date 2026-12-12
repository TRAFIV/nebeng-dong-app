<?php

namespace App\Filament\Resources\CostShares\Schemas;

use App\Models\CostShare;
use App\Models\Ride;
use App\Models\User;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Components\Utilities\Get;
use Filament\Schemas\Components\Utilities\Set;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;

/**
 * Form ongkos admin. Sampai pesanan Modul 2 bisa memicunya otomatis, admin
 * membuat baris ini manual: pilih penumpang dan rute, sisanya terisi dari
 * rute tetapi tetap bisa diubah. Konfirmasi pembayaran lewat aksi tabel
 * "Konfirmasi Pembayaran", bukan field di form ini (lihat CostSharesTable).
 */
class CostShareForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('Penumpang dan rute')
                    ->description('Pilih rute, detail perjalanan terisi sendiri.')
                    ->icon(Heroicon::OutlinedUser)
                    ->columns(2)
                    ->schema([
                        Select::make('user_id')
                            ->label('Penumpang')
                            ->relationship(
                                'user',
                                'name',
                                fn ($query) => $query->where('role', User::ROLE_PASSENGER),
                            )
                            ->searchable()
                            ->preload()
                            ->required(),
                        Select::make('ride_id')
                            ->label('Rute')
                            ->relationship('ride', 'origin_label')
                            ->getOptionLabelFromRecordUsing(
                                fn (Ride $record) => "{$record->origin_label} → {$record->destination_label} ({$record->departure_time})",
                            )
                            ->searchable()
                            ->preload()
                            ->required()
                            ->live()
                            ->afterStateUpdated(function (Get $get, Set $set): void {
                                $ride = Ride::find($get('ride_id'));
                                if ($ride === null) {
                                    return;
                                }
                                $set('driver_name', $ride->driver->name);
                                $set('origin', $ride->origin_label);
                                $set('destination', $ride->destination_label);
                                if (blank($get('fare_per_person'))) {
                                    $set('fare_per_person', $ride->fare_per_person === 0 ? null : $ride->fare_per_person);
                                }
                            }),
                    ]),
                Section::make('Detail perjalanan')
                    ->description('Terisi otomatis dari rute. Ubah kalau ada yang beda.')
                    ->icon(Heroicon::OutlinedMap)
                    ->columns(2)
                    ->schema([
                        TextInput::make('driver_name')
                            ->label('Nama pengemudi')
                            ->required()
                            ->maxLength(255),
                        DatePicker::make('trip_date')
                            ->label('Tanggal perjalanan')
                            ->required(),
                        TextInput::make('origin')
                            ->label('Asal')
                            ->required()
                            ->maxLength(255),
                        TextInput::make('destination')
                            ->label('Tujuan')
                            ->required()
                            ->maxLength(255),
                        Select::make('trip_status')
                            ->label('Status perjalanan')
                            ->options([
                                CostShare::TRIP_SCHEDULED => 'Dijadwalkan',
                                CostShare::TRIP_COMPLETED => 'Selesai',
                            ])
                            ->default(CostShare::TRIP_SCHEDULED)
                            ->required(),
                        TextInput::make('fare_per_person')
                            ->label('Ongkos per orang')
                            ->prefix('Rp')
                            ->integer()
                            ->minValue(0)
                            ->placeholder('Belum ditentukan')
                            ->helperText('Kosongkan kalau ongkosnya belum ditentukan.'),
                        TextInput::make('passenger_count')
                            ->label('Jumlah penumpang')
                            ->integer()
                            ->minValue(1)
                            ->suffix('orang')
                            ->placeholder('Belum ditentukan')
                            ->helperText('Dipakai untuk menghitung total ongkos perjalanan ini.'),
                    ]),
            ]);
    }
}
