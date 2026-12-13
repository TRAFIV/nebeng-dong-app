<?php

namespace App\Filament\Resources\CostShares\Pages;

use App\Filament\Resources\CostShares\CostShareResource;
use App\Models\CostShare;
use App\Services\PushNotifier;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditCostShare extends EditRecord
{
    protected static string $resource = CostShareResource::class;

    protected ?int $farePerPersonBeforeSave = null;

    /** Dicatat sebelum disimpan: sesudah save(), getOriginal() Eloquent sudah ikut berubah. */
    protected function beforeSave(): void
    {
        $this->farePerPersonBeforeSave = $this->getRecord()->fare_per_person;
    }

    /** Ongkos baru diatur/diubah admin: kabari penumpang, kecuali dikosongkan atau tidak berubah. */
    protected function afterSave(): void
    {
        /** @var CostShare $share */
        $share = $this->getRecord();
        $fare = $share->fare_per_person;
        if ($fare === null || $fare === $this->farePerPersonBeforeSave || $share->user === null) {
            return;
        }

        $title = $this->farePerPersonBeforeSave === null ? 'Ongkosmu sudah diatur' : 'Ongkosmu berubah';
        app(PushNotifier::class)->send(
            $share->user,
            'cost_share',
            $share->id,
            $title,
            "Ongkos ke {$share->driver_name} jadi Rp".number_format($fare, 0, ',', '.').'.',
        );
    }

    protected function getHeaderActions(): array
    {
        return [
            // Ongkos dari pesanan hilang sendiri kalau pesanannya dibatalkan.
            DeleteAction::make()->visible(fn (CostShare $record) => $record->booking_id === null),
        ];
    }
}
