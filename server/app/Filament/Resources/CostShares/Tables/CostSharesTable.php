<?php

namespace App\Filament\Resources\CostShares\Tables;

use App\Models\CostShare;
use App\Services\CompleteCostShareTrip;
use App\Services\PushNotifier;
use Filament\Actions\Action;
use Filament\Actions\ActionGroup;
use Filament\Actions\CreateAction;
use Filament\Actions\EditAction;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\ListRecords;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Symfony\Component\HttpKernel\Exception\HttpException;

class CostSharesTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('user.name')
                    ->label('Penumpang')
                    ->description(fn (CostShare $record) => $record->trip_date?->translatedFormat('D, d M Y'))
                    ->weight('semibold')
                    ->searchable(),
                TextColumn::make('origin')
                    ->label('Rute')
                    ->formatStateUsing(fn (CostShare $record) => "{$record->origin} → {$record->destination}")
                    ->description(fn (CostShare $record) => "Pengemudi: {$record->driver_name}")
                    ->wrap()
                    ->extraAttributes(['class' => 'nd-route-col'])
                    ->searchable(['origin', 'destination', 'driver_name']),
                TextColumn::make('fare_per_person')
                    ->label('Ongkos')
                    ->formatStateUsing(fn (?int $state) => 'Rp'.number_format((int) $state, 0, ',', '.'))
                    ->placeholder('Belum diatur')
                    ->sortable(),
                TextColumn::make('trip_status')
                    ->label('Perjalanan')
                    ->badge()
                    ->formatStateUsing(fn (string $state) => $state === CostShare::TRIP_COMPLETED ? 'Selesai' : 'Dijadwalkan')
                    ->icon(fn (string $state) => $state === CostShare::TRIP_COMPLETED ? Heroicon::OutlinedCheckCircle : Heroicon::OutlinedClock)
                    ->color(fn (string $state) => $state === CostShare::TRIP_COMPLETED ? 'success' : 'gray')
                    ->visibleFrom('xl'),
                TextColumn::make('payment_status')
                    ->label('Pembayaran')
                    ->badge()
                    ->formatStateUsing(fn (string $state) => match ($state) {
                        CostShare::PAYMENT_AWAITING_CONFIRMATION => 'Perlu dikonfirmasi',
                        CostShare::PAYMENT_CONFIRMED => 'Lunas',
                        default => 'Belum bayar',
                    })
                    ->icon(fn (string $state) => match ($state) {
                        CostShare::PAYMENT_AWAITING_CONFIRMATION => Heroicon::OutlinedExclamationCircle,
                        CostShare::PAYMENT_CONFIRMED => Heroicon::OutlinedCheckBadge,
                        default => Heroicon::OutlinedMinusCircle,
                    })
                    ->color(fn (string $state) => match ($state) {
                        CostShare::PAYMENT_AWAITING_CONFIRMATION => 'warning',
                        CostShare::PAYMENT_CONFIRMED => 'success',
                        default => 'gray',
                    }),
                TextColumn::make('updated_at')
                    ->label('Diubah')
                    ->since()
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->defaultSort('trip_date', 'desc')
            ->filters([
                SelectFilter::make('trip_status')
                    ->label('Status perjalanan')
                    ->options([
                        CostShare::TRIP_SCHEDULED => 'Dijadwalkan',
                        CostShare::TRIP_COMPLETED => 'Selesai',
                    ]),
                SelectFilter::make('payment_status')
                    ->label('Status pembayaran')
                    ->options([
                        CostShare::PAYMENT_UNREPORTED => 'Belum bayar',
                        CostShare::PAYMENT_AWAITING_CONFIRMATION => 'Perlu dikonfirmasi',
                        CostShare::PAYMENT_CONFIRMED => 'Lunas',
                    ]),
            ])
            ->recordActions([
                // Perjalanan selesai: ongkos bisa dibayar dan pengemudi bisa dinilai.
                Action::make('markCompleted')
                    ->after(fn (ListRecords $livewire) => $livewire->dispatch('refresh-sidebar'))
                    ->label('Tandai selesai')
                    ->icon(Heroicon::OutlinedFlag)
                    ->color('gray')
                    ->visible(fn (CostShare $record) => $record->trip_status === CostShare::TRIP_SCHEDULED)
                    ->disabled(fn (CostShare $record) => $record->trip_date->isAfter(today()))
                    ->tooltip(fn (CostShare $record) => $record->trip_date->isAfter(today())
                        ? 'Bisa ditandai mulai '.$record->trip_date->translatedFormat('D, d M')
                        : null)
                    ->requiresConfirmation()
                    ->modalHeading('Tandai perjalanan selesai?')
                    ->modalDescription('Penumpang diberi tahu, lalu bisa membayar ongkos dan menilai pengemudi.')
                    ->modalSubmitActionLabel('Tandai selesai')
                    ->action(function (CostShare $record): void {
                        try {
                            app(CompleteCostShareTrip::class)->handle(auth()->user(), $record);
                        } catch (HttpException $error) {
                            Notification::make()->title($error->getMessage())->danger()->send();

                            return;
                        }
                        Notification::make()->title('Perjalanan ditandai selesai')->success()->send();
                    }),
                // Satu-satunya cara payment_status pindah ke confirmed; tidak
                // ada di form supaya admin tidak mengubahnya secara bebas.
                Action::make('confirmPayment')
                    ->after(fn (ListRecords $livewire) => $livewire->dispatch('refresh-sidebar'))
                    ->label('Konfirmasi')
                    ->tooltip('Konfirmasi pembayaran sudah diterima pengemudi')
                    ->icon(Heroicon::OutlinedCheckCircle)
                    ->color('success')
                    ->visible(fn (CostShare $record) => $record->payment_status === CostShare::PAYMENT_AWAITING_CONFIRMATION)
                    ->requiresConfirmation()
                    ->modalHeading('Konfirmasi pembayaran?')
                    ->modalDescription('Tandai ongkos ini sudah lunas diterima pengemudi?')
                    ->modalSubmitActionLabel('Konfirmasi')
                    ->action(function (CostShare $record): void {
                        $record->update([
                            'payment_status' => CostShare::PAYMENT_CONFIRMED,
                            'confirmed_at' => now(),
                        ]);
                        self::notifyPassenger(
                            $record,
                            'Pembayaran lunas ✅',
                            "Pembayaranmu ke {$record->driver_name} sudah dikonfirmasi. Makasih!",
                        );
                        Notification::make()
                            ->title('Pembayaran dikonfirmasi')
                            ->success()
                            ->send();
                    }),
                // Yang jarang dipakai disimpan di menu supaya tabel tidak sesak.
                ActionGroup::make([
                    // Laporan "Sudah Bayar" keliru: kembali ke belum bayar supaya bisa dilaporkan ulang.
                    Action::make('rejectPayment')
                        ->after(fn (ListRecords $livewire) => $livewire->dispatch('refresh-sidebar'))
                        ->label('Belum diterima')
                        ->icon(Heroicon::OutlinedXCircle)
                        ->color('danger')
                        ->visible(fn (CostShare $record) => $record->payment_status === CostShare::PAYMENT_AWAITING_CONFIRMATION)
                        ->requiresConfirmation()
                        ->modalHeading('Pembayarannya belum diterima?')
                        ->modalDescription('Statusnya kembali jadi belum bayar, dan penumpang diminta mengecek lagi.')
                        ->modalSubmitActionLabel('Belum diterima')
                        ->action(function (CostShare $record): void {
                            $record->update([
                                'payment_status' => CostShare::PAYMENT_UNREPORTED,
                                'declared_at' => null,
                            ]);
                            self::notifyPassenger(
                                $record,
                                'Pembayaranmu belum diterima',
                                "{$record->driver_name} belum menerima ongkosmu. Cek lagi, lalu lapor ulang di Ongkos, ya.",
                            );
                            Notification::make()->title('Status kembali ke belum bayar')->success()->send();
                        }),
                    EditAction::make()->label('Ubah'),
                ])->tooltip('Aksi lain'),
            ])
            ->emptyStateIcon(Heroicon::OutlinedBanknotes)
            ->emptyStateHeading('Tidak ada ongkos di sini')
            ->emptyStateDescription('Ongkos muncul sendiri setelah pesanan diterima. Catat manual hanya untuk perjalanan di luar aplikasi.')
            ->emptyStateActions([
                CreateAction::make()->label('Catat ongkos')->icon(Heroicon::OutlinedPlus),
            ]);
    }

    /** Kabari HP penumpang; data lengkapnya tetap diambil aplikasi dari REST. */
    private static function notifyPassenger(CostShare $record, string $title, string $body): void
    {
        if ($record->user !== null) {
            app(PushNotifier::class)->send($record->user, 'cost_share', $record->id, $title, $body);
        }
    }
}
