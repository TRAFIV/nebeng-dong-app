<?php

namespace App\Filament\Resources\Bookings\Tables;

use App\Exceptions\ConflictException;
use App\Models\Booking;
use App\Services\PushNotifier;
use Filament\Actions\Action;
use Filament\Actions\ViewAction;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\ListRecords;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class BookingsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user.name')
                    ->label('Penumpang')
                    ->description(fn (Booking $record) => $record->pickup_location)
                    ->weight('semibold')
                    ->wrap()
                    ->searchable(['name', 'pickup_location']),
                TextColumn::make('origin')
                    ->label('Rute')
                    ->formatStateUsing(fn (Booking $record) => "{$record->origin} → {$record->destination}")
                    ->description(fn (Booking $record) => "Pengemudi: {$record->driver_name}")
                    ->wrap()
                    ->extraAttributes(['class' => 'nd-route-col'])
                    ->searchable(['origin', 'destination', 'driver_name']),
                TextColumn::make('trip_date')
                    ->label('Berangkat')
                    ->formatStateUsing(fn (Booking $record) => $record->trip_date->translatedFormat('D, d M Y'))
                    ->description(fn (Booking $record) => "Jam {$record->departure_time}")
                    ->sortable(),
                TextColumn::make('seats')
                    ->label('Kursi')
                    ->description(fn (Booking $record) => $record->status === Booking::STATUS_WAITING && $record->ride !== null
                        ? 'sisa '.$record->ride->seatsLeftOn($record->trip_date)
                        : null)
                    ->tooltip('Sisa kursi dihitung untuk tanggal berangkat itu')
                    ->visibleFrom('md'),
                TextColumn::make('status')
                    ->label('Status')
                    ->badge()
                    ->state(fn (Booking $record) => $record->trip_status === Booking::TRIP_COMPLETED ? 'completed' : $record->status)
                    ->formatStateUsing(fn (string $state) => match ($state) {
                        'completed' => 'Selesai',
                        Booking::STATUS_ACCEPTED => 'Diterima',
                        Booking::STATUS_REJECTED => 'Ditolak',
                        Booking::STATUS_CANCELLED => 'Dibatalkan',
                        default => 'Menunggu',
                    })
                    ->icon(fn (string $state) => match ($state) {
                        'completed' => Heroicon::OutlinedFlag,
                        Booking::STATUS_ACCEPTED => Heroicon::OutlinedCheckCircle,
                        Booking::STATUS_REJECTED, Booking::STATUS_CANCELLED => Heroicon::OutlinedXCircle,
                        default => Heroicon::OutlinedClock,
                    })
                    ->color(fn (string $state) => match ($state) {
                        'completed', Booking::STATUS_ACCEPTED => 'success',
                        Booking::STATUS_REJECTED => 'danger',
                        Booking::STATUS_CANCELLED => 'gray',
                        default => 'warning',
                    }),
                TextColumn::make('created_at')
                    ->label('Diajukan')
                    ->since()
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->defaultSort('created_at', 'desc')
            ->modifyQueryUsing(fn (Builder $query) => $query->with(['user', 'ride']))
            ->emptyStateIcon(Heroicon::OutlinedTicket)
            ->emptyStateHeading('Belum ada pesanan di sini')
            ->emptyStateDescription('Pesanan muncul setelah penumpang mengajukan tebengan dari aplikasi.')
            ->recordActions([
                Action::make('accept')
                    ->after(fn (ListRecords $livewire) => $livewire->dispatch('refresh-sidebar'))
                    ->label('Terima')
                    ->icon(Heroicon::OutlinedCheckCircle)
                    ->color('success')
                    ->visible(fn (Booking $record) => $record->status === Booking::STATUS_WAITING)
                    ->disabled(fn (Booking $record) => $record->acceptBlocker() !== null)
                    ->tooltip(fn (Booking $record) => $record->acceptBlocker())
                    ->requiresConfirmation()
                    ->modalHeading('Terima pesanan ini?')
                    ->modalDescription('Pastikan pengemudinya setuju. Kursi tanggal itu berkurang, perjalanan dan ongkosnya dibuat otomatis, lalu penumpang dikabari.')
                    ->modalSubmitActionLabel('Terima')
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
                    ->after(fn (ListRecords $livewire) => $livewire->dispatch('refresh-sidebar'))
                    ->label('Tolak')
                    ->icon(Heroicon::OutlinedXCircle)
                    ->color('danger')
                    ->visible(fn (Booking $record) => $record->status === Booking::STATUS_WAITING)
                    ->requiresConfirmation()
                    ->modalHeading('Tolak pesanan ini?')
                    ->modalDescription('Penumpang akan dikabari supaya bisa mencari tebengan lain.')
                    ->modalSubmitActionLabel('Tolak')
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
                // Mis. pengemudi sakit: ongkos dan perjalanannya ikut terhapus.
                Action::make('cancelAccepted')
                    ->after(fn (ListRecords $livewire) => $livewire->dispatch('refresh-sidebar'))
                    ->label('Batalkan')
                    ->icon(Heroicon::OutlinedXCircle)
                    ->color('danger')
                    ->visible(fn (Booking $record) => $record->status === Booking::STATUS_ACCEPTED
                        && $record->trip_status === Booking::TRIP_SCHEDULED)
                    ->requiresConfirmation()
                    ->modalHeading('Batalkan pesanan yang sudah diterima?')
                    ->modalDescription('Pakai kalau pengemudinya batal jalan. Ongkos dan perjalanannya dihapus, kursinya kembali, dan penumpang dikabari.')
                    ->modalSubmitActionLabel('Batalkan pesanan')
                    ->modalCancelActionLabel('Kembali')
                    ->action(function (Booking $record): void {
                        try {
                            $record->cancel(byAdmin: true);
                        } catch (ConflictException $e) {
                            Notification::make()->title('Belum bisa dibatalkan')->body($e->getMessage())->danger()->send();

                            return;
                        }
                        if ($record->user !== null) {
                            app(PushNotifier::class)->send(
                                $record->user,
                                'booking',
                                $record->id,
                                'Tebenganmu dibatalkan',
                                "Maaf, {$record->driver_name} batal jalan ".$record->trip_date->translatedFormat('D, d M').'. Cari tebengan lain, ya.',
                            );
                        }
                        Notification::make()->title('Pesanan dibatalkan')->success()->send();
                    }),
                ViewAction::make()->label('Detail')->modalHeading('Detail pesanan'),
            ]);
    }
}
