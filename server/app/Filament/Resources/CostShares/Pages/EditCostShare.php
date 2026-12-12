<?php

namespace App\Filament\Resources\CostShares\Pages;

use App\Filament\Resources\CostShares\CostShareResource;
use App\Models\CostShare;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditCostShare extends EditRecord
{
    protected static string $resource = CostShareResource::class;

    protected function getHeaderActions(): array
    {
        return [
            // Ongkos dari pesanan hilang sendiri kalau pesanannya dibatalkan.
            DeleteAction::make()->visible(fn (CostShare $record) => $record->booking_id === null),
        ];
    }
}
