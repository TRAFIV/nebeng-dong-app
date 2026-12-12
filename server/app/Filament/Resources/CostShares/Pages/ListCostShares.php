<?php

namespace App\Filament\Resources\CostShares\Pages;

use App\Filament\Resources\CostShares\CostShareResource;
use App\Models\CostShare;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ListRecords;
use Filament\Schemas\Components\Tabs\Tab;
use Illuminate\Database\Eloquent\Builder;

class ListCostShares extends ListRecords
{
    protected static string $resource = CostShareResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make()->label('Catat ongkos')->icon('heroicon-o-plus'),
        ];
    }

    public function getTabs(): array
    {
        // Angka dihitung saat tampil, supaya ikut berubah setelah aksi baris.
        return [
            'semua' => Tab::make('Semua'),
            'menunggu' => Tab::make('Perlu dikonfirmasi')
                ->badge(fn () => CostShare::where('payment_status', CostShare::PAYMENT_AWAITING_CONFIRMATION)->count() ?: null)
                ->badgeColor('warning')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('payment_status', CostShare::PAYMENT_AWAITING_CONFIRMATION)),
            'belum-selesai' => Tab::make('Belum selesai')
                ->badge(fn () => CostShare::where('trip_status', CostShare::TRIP_SCHEDULED)->count() ?: null)
                ->badgeColor('gray')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('trip_status', CostShare::TRIP_SCHEDULED)),
            'lunas' => Tab::make('Lunas')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('payment_status', CostShare::PAYMENT_CONFIRMED)),
        ];
    }
}
