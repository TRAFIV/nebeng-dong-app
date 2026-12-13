<?php

namespace App\Filament\Resources\Rides\Pages;

use App\Filament\Resources\Rides\RideResource;
use App\Filament\Resources\Rides\Schemas\RideForm;
use Filament\Resources\Pages\CreateRecord;
use Filament\Resources\Pages\CreateRecord\Concerns\HasWizard;

class CreateRide extends CreateRecord
{
    use HasWizard;

    protected static string $resource = RideResource::class;

    public function getSteps(): array
    {
        return RideForm::steps();
    }

    protected function mutateFormDataBeforeCreate(array $data): array
    {
        $data['seats_available'] ??= $data['seat_capacity'];

        return RideForm::withRoute(RideForm::withSchedule($data)) ?? $this->halt();
    }

    protected function getCreatedNotificationTitle(): ?string
    {
        return 'Rute dibuat dan tampil di aplikasi';
    }
}
