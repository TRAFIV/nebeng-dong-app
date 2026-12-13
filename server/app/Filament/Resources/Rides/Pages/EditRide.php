<?php

namespace App\Filament\Resources\Rides\Pages;

use App\Filament\Resources\Rides\RideResource;
use App\Filament\Resources\Rides\Schemas\RideForm;
use App\Models\Driver;
use App\Models\Ride;
use App\Models\Trip;
use App\Services\PushNotifier;
use Filament\Actions\DeleteAction;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\EditRecord;

class EditRide extends EditRecord
{
    protected static string $resource = RideResource::class;

    /** "07.30" (kolom/API) → "07:30" yang dibaca pemilih jam, plus jenis jadwalnya. */
    protected function mutateFormDataBeforeFill(array $data): array
    {
        if (filled($data['departure_time'] ?? null)) {
            $data['departure_time'] = str_replace('.', ':', $data['departure_time']);
        }
        $data['schedule_kind'] = $this->getRecord()->scheduleKind();

        return $data;
    }

    /** Jalur dikosongkan admin dihitung ulang dari asal dan tujuan. */
    protected function mutateFormDataBeforeSave(array $data): array
    {
        return RideForm::withRoute(RideForm::withSchedule($data)) ?? $this->halt();
    }

    /** Kendaraan diganti: pesanan yang masih berjalan ikut berubah dan dikabari. */
    protected function afterSave(): void
    {
        /** @var Ride $ride */
        $ride = $this->getRecord();
        if (! $ride->wasChanged('vehicle_type')) {
            return;
        }

        $bookings = $ride->openBookings()->with('user')->get();
        $ride->openBookings()->update(['vehicle_type' => $ride->vehicle_type]);
        $vehicle = mb_strtolower(Driver::VEHICLE_TYPES[$ride->vehicle_type]);
        foreach ($bookings as $booking) {
            if ($booking->user !== null) {
                app(PushNotifier::class)->send(
                    $booking->user,
                    'booking',
                    $booking->id,
                    "Tebenganmu jadi naik {$vehicle}",
                    "{$booking->driver_name} memakai {$vehicle} untuk ".$booking->trip_date->translatedFormat('D, d M').'. Cek pesananmu, ya.',
                );
            }
        }
    }

    protected function getSavedNotificationTitle(): ?string
    {
        return 'Rute disimpan';
    }

    protected function getHeaderActions(): array
    {
        return [
            DeleteAction::make()
                ->before(function (Ride $record, DeleteAction $action): void {
                    if (Trip::where('ride_id', $record->id)->exists()) {
                        Notification::make()
                            ->title('Rute ini sudah punya perjalanan')
                            ->body('Riwayat penumpang masih membutuhkannya. Matikan "Tampilkan di aplikasi" untuk menyembunyikannya.')
                            ->warning()
                            ->send();
                        $action->cancel();
                    }
                }),
        ];
    }
}
