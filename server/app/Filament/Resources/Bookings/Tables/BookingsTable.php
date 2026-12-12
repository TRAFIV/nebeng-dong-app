<?php

namespace App\Filament\Resources\Bookings\Tables;

use App\Exceptions\ConflictException;
use App\Models\Booking;
use App\Services\PushNotifier;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Notifications\Notification;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class BookingsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user.name')
                    ->label('Penumpang')
                    ->searchable(),
                TextColumn::make('driver_name')
                    ->label('Pengemudi')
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
                TextColumn::make('seats')
                    ->label('Kursi')
                    ->sortable(),
                TextColumn::make('pickup_location')
                    ->label('Titik jemput')
                    ->limit(30)
                    ->searchable(),
                TextColumn::make('status')
                    ->label('Status')
                    ->formatStateUsing(fn (string $state) => match ($state) {
                        Booking::STATUS_ACCEPTED => 'Diterima',
                        Booking::STATUS_REJECTED => 'Ditolak',
                        Booking::STATUS_CANCELLED => 'Dibatalkan',
                        default => 'Menunggu',
                    })
                    ->badge()
                    ->color(fn (string $state) => match ($state) {
                        Booking::STATUS_ACCEPTED => 'success',
                        Booking::STATUS_WAITING => 'warning',
                        Booking::STATUS_REJECTED => 'danger',
                        default => 'gray',
                    }),
                TextColumn::make('trip_status')
                    ->label('Perjalanan')
                    ->formatStateUsing(fn (string $state) => $state === Booking::TRIP_COMPLETED ? 'Selesai' : 'Dijadwalkan')
                    ->badge()
                    ->color(fn (string $state) => $state === Booking::TRIP_COMPLETED ? 'success' : 'gray')
                    ->toggleable(isToggledHiddenByDefault: true),
                TextColumn::make('created_at')
                    ->label('Diajukan')
                    ->dateTime('d M Y H.i')
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->defaultSort('created_at', 'desc')
            ->filters([
                SelectFilter::make('status')
                    ->label('Status pesanan')
                    ->options([
                        Booking::STATUS_WAITING => 'Menunggu',
                        Booking::STATUS_ACCEPTED => 'Diterima',
                        Booking::STATUS_REJECTED => 'Ditolak',
                        Booking::STATUS_CANCELLED => 'Dibatalkan',
                    ]),
                SelectFilter::make('trip_status')
                    ->label('Status perjalanan')
                    ->options([
                        Booking::TRIP_SCHEDULED => 'Dijadwalkan',
                        Booking::TRIP_COMPLETED => 'Selesai',
                    ]),
            ])
            ->recordActions([
                Action::make('accept')
                    ->label('Terima')
                    ->icon('heroicon-o-check-circle')
                    ->color('success')
                    ->visible(fn (Booking $record) => $record->status === Booking::STATUS_WAITING)
                    ->requiresConfirmation()
                    ->modalDescription('Terima permintaan tebengan ini? Kuota kursi untuk tanggal keberangkatan akan dikurangi.')
                    ->action(function (Booking $record): void {
                        try {
                            $record->accept();
                        } catch (ConflictException $e) {
                            Notification::make()
                                ->title('Gagal menerima pesanan')
                                ->body($e->getMessage())
                                ->danger()
                                ->send();

                            return;
                        }

                        if ($record->user !== null) {
                            app(PushNotifier::class)->send(
                                $record->user,
                                'booking',
                                $record->id,
                                'Pesananmu diterima!',
                                "Siap-siap di {$record->pickup_location}, ya.",
                            );
                        }

                        Notification::make()
                            ->title('Pesanan diterima')
                            ->success()
                            ->send();
                    }),
                Action::make('reject')
                    ->label('Tolak')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->visible(fn (Booking $record) => $record->status === Booking::STATUS_WAITING)
                    ->requiresConfirmation()
                    ->modalDescription('Tolak permintaan tebengan ini?')
                    ->action(function (Booking $record): void {
                        try {
                            $record->reject();
                        } catch (ConflictException $e) {
                            Notification::make()
                                ->title('Gagal menolak pesanan')
                                ->body($e->getMessage())
                                ->danger()
                                ->send();

                            return;
                        }

                        if ($record->user !== null) {
                            app(PushNotifier::class)->send(
                                $record->user,
                                'booking',
                                $record->id,
                                'Pesanan belum bisa diterima',
                                'Coba cari tebengan lain, ya.',
                            );
                        }

                        Notification::make()
                            ->title('Pesanan ditolak')
                            ->warning()
                            ->send();
                    }),
                EditAction::make(),
            ]);
    }
}
