<?php

namespace App\Filament\Resources\CostShares\Pages;

use App\Filament\Resources\CostShares\CostShareResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ListRecords;

class ListCostShares extends ListRecords
{
    protected static string $resource = CostShareResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make(),
        ];
    }
}
