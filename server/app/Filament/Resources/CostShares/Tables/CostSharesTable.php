<?php

namespace App\Filament\Resources\CostShares\Tables;

use App\Models\CostShare;
use Filament\Actions\Action;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Notifications\Notification;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class CostSharesTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user.name')
                    ->label('Penumpang')
                    ->searchable(),
                TextColumn::make('origin')
                    ->label('Asal')
                    ->searchable(),
                TextColumn::make('destination')
                    ->label('Tujuan')
                    ->searchable(),
                TextColumn::make('trip_date')
                    ->label('Tanggal')
                    ->date('d M Y')
                    ->sortable(),
                TextColumn::make('trip_status')
                    ->label('Perjalanan')
                    ->formatStateUsing(fn (string $state) => $state === CostShare::TRIP_COMPLETED ? 'Selesai' : 'Berjalan')
                    ->badge()
                    ->color(fn (string $state) => $state === CostShare::TRIP_COMPLETED ? 'success' : 'gray'),
                TextColumn::make('fare_per_person')
                    ->label('Ongkos')
                    ->formatStateUsing(fn (?int $state) => $state === null
                        ? 'Belum diatur'
                        : 'Rp'.number_format($state, 0, ',', '.'))
                    ->sortable(),
                TextColumn::make('payment_status')
                    ->label('Pembayaran')
                    ->formatStateUsing(fn (string $state) => match ($state) {
                        CostShare::PAYMENT_AWAITING_CONFIRMATION => 'Menunggu konfirmasi',
                        CostShare::PAYMENT_CONFIRMED => 'Terkonfirmasi',
                        default => 'Belum dilaporkan',
                    })
                    ->badge()
                    ->color(fn (string $state) => match ($state) {
                        CostShare::PAYMENT_AWAITING_CONFIRMATION => 'warning',
                        CostShare::PAYMENT_CONFIRMED => 'success',
                        default => 'gray',
                    }),
                TextColumn::make('updated_at')
                    ->label('Diubah')
                    ->dateTime('d M Y H.i')
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->defaultSort('trip_date', 'desc')
            ->filters([
                SelectFilter::make('trip_status')
                    ->label('Status perjalanan')
                    ->options([
                        CostShare::TRIP_SCHEDULED => 'Berjalan',
                        CostShare::TRIP_COMPLETED => 'Selesai',
                    ]),
                SelectFilter::make('payment_status')
                    ->label('Status pembayaran')
                    ->options([
                        CostShare::PAYMENT_UNREPORTED => 'Belum dilaporkan',
                        CostShare::PAYMENT_AWAITING_CONFIRMATION => 'Menunggu konfirmasi',
                        CostShare::PAYMENT_CONFIRMED => 'Terkonfirmasi',
                    ]),
            ])
            ->recordActions([
                // Satu-satunya cara payment_status pindah ke confirmed; tidak
                // ada di form supaya admin tidak mengubahnya secara bebas.
                Action::make('confirmPayment')
                    ->label('Konfirmasi Pembayaran')
                    ->icon('heroicon-o-check-circle')
                    ->color('success')
                    ->visible(fn (CostShare $record) => $record->payment_status === CostShare::PAYMENT_AWAITING_CONFIRMATION)
                    ->requiresConfirmation()
                    ->modalDescription('Tandai ongkos ini sudah lunas diterima pengemudi?')
                    ->action(function (CostShare $record): void {
                        $record->update([
                            'payment_status' => CostShare::PAYMENT_CONFIRMED,
                            'confirmed_at' => now(),
                        ]);
                        Notification::make()
                            ->title('Pembayaran dikonfirmasi')
                            ->success()
                            ->send();
                    }),
                EditAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }
}
