<?php

namespace App\Filament\Resources\Drivers\Schemas;

use App\Models\Driver;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\ToggleButtons;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;

class DriverForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->columns(['default' => 1, 'lg' => 2])
            ->components([
                Section::make('Profil')
                    ->icon(Heroicon::OutlinedUser)
                    ->schema([
                        TextInput::make('name')
                            ->label('Nama')
                            ->helperText('Nama ini yang dilihat penumpang.')
                            ->required()
                            ->maxLength(255),
                        TextInput::make('phone')
                            ->label('No. HP')
                            ->helperText('Hanya terlihat oleh admin, tidak dikirim ke aplikasi.')
                            ->tel()
                            ->prefixIcon(Heroicon::OutlinedPhone)
                            ->maxLength(30),
                    ]),
                Section::make('Kendaraan')
                    ->icon(Heroicon::OutlinedTruck)
                    ->schema([
                        ToggleButtons::make('vehicle_type')
                            ->label('Kendaraan yang biasa dipakai')
                            ->options([
                                Driver::VEHICLE_CAR => '🚗 Mobil',
                                Driver::VEHICLE_MOTOR => '🏍️ Motor',
                            ])
                            ->default(Driver::VEHICLE_CAR)
                            ->inline()
                            ->required()
                            ->helperText('Jadi pilihan awal saat membuat rute, dan bisa diganti di tiap rute.'),
                        TextInput::make('vehicle')
                            ->label('Detail kendaraan')
                            ->placeholder('Plat nomor dan warna, mis. BA 1234 XY, hitam')
                            ->helperText('Hanya terlihat oleh admin.')
                            ->maxLength(255),
                    ]),
                Section::make('Statistik')
                    ->icon(Heroicon::OutlinedStar)
                    ->description('Dihitung otomatis dari perjalanan dan penilaian penumpang.')
                    ->columns(2)
                    ->columnSpanFull()
                    ->hiddenOn('create')
                    ->schema([
                        TextInput::make('rating')
                            ->label('Rating')
                            ->prefix('⭐')
                            ->formatStateUsing(fn ($state) => (float) $state > 0 ? number_format((float) $state, 1, ',', '.') : 'Belum ada')
                            ->disabled()
                            ->dehydrated(false),
                        TextInput::make('trip_count')
                            ->label('Jumlah perjalanan')
                            ->suffix('kali')
                            ->disabled()
                            ->dehydrated(false),
                    ]),
            ]);
    }
}
