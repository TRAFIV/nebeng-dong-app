<?php

namespace App\Filament\Resources\Rides\Pages;

use App\Filament\Resources\Rides\RideResource;
use App\Filament\Resources\Rides\Schemas\RideForm;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditRide extends EditRecord
{
    protected static string $resource = RideResource::class;

    /** "07.30" (kolom/API) → "07:30" yang dibaca pemilih jam. */
    protected function mutateFormDataBeforeFill(array $data): array
    {
        if (filled($data['departure_time'] ?? null)) {
            $data['departure_time'] = str_replace('.', ':', $data['departure_time']);
        }

        return $data;
    }

    /** Jalur dikosongkan admin dihitung ulang dari asal dan tujuan. */
    protected function mutateFormDataBeforeSave(array $data): array
    {
        return RideForm::withRoute($data) ?? $this->halt();
    }

    protected function getSavedNotificationTitle(): ?string
    {
        return 'Rute disimpan';
    }

    protected function getHeaderActions(): array
    {
        return [
            DeleteAction::make(),
        ];
    }
}
