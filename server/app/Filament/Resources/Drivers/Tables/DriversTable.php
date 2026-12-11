<?php

namespace App\Filament\Resources\Drivers\Tables;

use App\Models\Driver;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\CreateAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class DriversTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('name')
                    ->label('Nama')
                    ->description(fn (Driver $record) => $record->vehicle ?: null)
                    ->weight('semibold')
                    ->searchable(),
                TextColumn::make('vehicle_type')
                    ->label('Kendaraan')
                    ->badge()
                    ->formatStateUsing(fn (?string $state) => $state === Driver::VEHICLE_MOTOR ? '🏍️ Motor' : '🚗 Mobil')
                    ->color('gray'),
                TextColumn::make('rating')
                    ->label('Rating')
                    ->formatStateUsing(fn ($state) => (float) $state > 0
                        ? '⭐ '.number_format((float) $state, 1, ',', '.')
                        : 'Belum ada')
                    ->sortable(),
                TextColumn::make('rides_count')
                    ->label('Rute')
                    ->counts('rides')
                    ->badge()
                    ->color(fn (int $state) => $state === 0 ? 'gray' : 'primary')
                    ->sortable(),
                TextColumn::make('trip_count')
                    ->label('Perjalanan')
                    ->suffix('x')
                    ->sortable()
                    ->visibleFrom('md'),
                TextColumn::make('phone')
                    ->label('No. HP')
                    ->icon(Heroicon::OutlinedPhone)
                    ->copyable()
                    ->copyMessage('Nomor disalin')
                    ->placeholder('-')
                    ->visibleFrom('lg'),
            ])
            ->defaultSort('name')
            ->filters([
                SelectFilter::make('vehicle_type')
                    ->label('Jenis kendaraan')
                    ->options(Driver::VEHICLE_TYPES),
            ])
            ->recordActions([
                EditAction::make()->label('Ubah'),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ])
            ->emptyStateIcon(Heroicon::OutlinedUserGroup)
            ->emptyStateHeading('Belum ada pengemudi')
            ->emptyStateDescription('Tambahkan pengemudi dulu, lalu buatkan rutenya.')
            ->emptyStateActions([
                CreateAction::make()->label('Tambah pengemudi')->icon(Heroicon::OutlinedPlus),
            ]);
    }
}
