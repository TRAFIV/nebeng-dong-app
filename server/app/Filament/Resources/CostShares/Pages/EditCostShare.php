<?php

namespace App\Filament\Resources\CostShares\Pages;

use App\Filament\Resources\CostShares\CostShareResource;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditCostShare extends EditRecord
{
    protected static string $resource = CostShareResource::class;

    protected function getHeaderActions(): array
    {
        return [
            DeleteAction::make(),
        ];
    }
}
