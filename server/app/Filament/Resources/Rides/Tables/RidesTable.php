<?php

namespace App\Filament\Resources\Rides\Tables;

use App\Models\Driver;
use App\Models\Ride;
use Filament\Actions\CreateAction;
use Filament\Actions\EditAction;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class RidesTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('origin_label')
                    ->label('Rute')
                    ->formatStateUsing(fn (Ride $record) => "{$record->origin_label} → {$record->destination_label}")
                    ->description(fn (Ride $record) => $record->run_date === null
                        ? $record->schedule
                        : 'Sekali jalan · '.$record->schedule)
                    ->icon(Heroicon::OutlinedMapPin)
                    ->iconColor('primary')
                    ->weight('semibold')
                    ->wrap()
                    ->extraAttributes(['class' => 'nd-route-col'])
                    ->searchable(['origin_label', 'destination_label']),
                TextColumn::make('driver.name')
                    ->label('Pengemudi')
                    ->description(fn (Ride $record) => $record->driver?->vehicle_type === Driver::VEHICLE_MOTOR ? '🏍️ Motor' : '🚗 Mobil')
                    ->searchable()
                    ->visibleFrom('md'),
                TextColumn::make('departure_time')
                    ->label('Cabut')
                    ->icon(Heroicon::OutlinedClock)
                    ->sortable(),
                TextColumn::make('seats_left')
                    ->label('Sisa kursi')
                    ->tooltip('Dihitung dari pesanan yang diterima pada tanggal jalan terdekat')
                    ->badge()
                    ->state(fn (Ride $record) => $record->seatsLeftOn($record->nextRunDate()))
                    ->formatStateUsing(fn (int $state, Ride $record) => match (true) {
                        $record->hasEnded() => 'Sudah lewat',
                        $state === 0 => 'Habis',
                        default => "{$state} dari {$record->seat_capacity}",
                    })
                    ->description(fn (Ride $record) => $record->nextRunDate()->translatedFormat('D, d M'))
                    ->color(fn (int $state, Ride $record) => match (true) {
                        $record->hasEnded() => 'gray',
                        $state === 0 => 'danger',
                        $state === 1 => 'warning',
                        default => 'success',
                    }),
                TextColumn::make('fare_per_person')
                    ->label('Ongkos')
                    ->formatStateUsing(fn (int $state) => $state === 0
                        ? 'Belum diatur'
                        : 'Rp'.number_format($state, 0, ',', '.'))
                    ->color(fn (int $state) => $state === 0 ? 'warning' : null)
                    ->sortable()
                    ->visibleFrom('md'),
                ToggleColumn::make('is_active')
                    ->label('Tampil')
                    ->tooltip('Tampilkan di aplikasi'),
                TextColumn::make('updated_at')
                    ->label('Diubah')
                    ->since()
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->defaultSort('departure_time')
            ->filters([
                SelectFilter::make('driver_id')
                    ->label('Pengemudi')
                    ->relationship('driver', 'name')
                    ->searchable()
                    ->preload(),
            ])
            ->recordActions([
                EditAction::make()->label('Ubah'),
            ])
            ->emptyStateIcon(Heroicon::OutlinedMap)
            ->emptyStateHeading('Belum ada rute di sini')
            ->emptyStateDescription('Buat rute supaya penumpang bisa menemukan tebengan yang searah.')
            ->emptyStateActions([
                CreateAction::make()->label('Buat rute')->icon(Heroicon::OutlinedPlus),
            ]);
    }
}
