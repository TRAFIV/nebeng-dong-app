<?php

namespace App\Filament\Resources\Rides\Pages;

use App\Filament\Resources\Rides\RideResource;
use App\Models\Ride;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ListRecords;
use Filament\Schemas\Components\Tabs\Tab;
use Illuminate\Database\Eloquent\Builder;

class ListRides extends ListRecords
{
    protected static string $resource = RideResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make()->label('Buat rute')->icon('heroicon-o-plus'),
        ];
    }

    public function getTabs(): array
    {
        $count = fn (callable $scope) => $scope(Ride::query())->count();

        return [
            'semua' => Tab::make('Semua'),
            'tampil' => Tab::make('Tampil')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('is_active', true)),
            'penuh' => Tab::make('Kursi habis')
                ->badge($count(fn ($q) => $q->where('is_active', true)->where('seats_available', 0)) ?: null)
                ->badgeColor('danger')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('seats_available', 0)),
            'tanpa-ongkos' => Tab::make('Ongkos belum diatur')
                ->badge($count(fn ($q) => $q->where('is_active', true)->where('fare_per_person', 0)) ?: null)
                ->badgeColor('warning')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('fare_per_person', 0)),
            'disembunyikan' => Tab::make('Disembunyikan')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('is_active', false)),
        ];
    }
}
