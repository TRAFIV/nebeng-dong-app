<?php

namespace App\Filament\Resources\CostShares;

use App\Filament\Resources\CostShares\Pages\CreateCostShare;
use App\Filament\Resources\CostShares\Pages\EditCostShare;
use App\Filament\Resources\CostShares\Pages\ListCostShares;
use App\Filament\Resources\CostShares\Schemas\CostShareForm;
use App\Filament\Resources\CostShares\Tables\CostSharesTable;
use App\Models\CostShare;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Table;

class CostShareResource extends Resource
{
    protected static ?string $model = CostShare::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBanknotes;

    protected static ?string $modelLabel = 'ongkos';

    protected static ?string $pluralModelLabel = 'Ongkos';

    protected static ?int $navigationSort = 3;

    protected static string|\UnitEnum|null $navigationGroup = 'Keuangan';

    /** Angka di menu: pembayaran yang menunggu konfirmasi admin. */
    public static function getNavigationBadge(): ?string
    {
        $count = CostShare::where('payment_status', CostShare::PAYMENT_AWAITING_CONFIRMATION)->count();

        return $count > 0 ? (string) $count : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'warning';
    }

    public static function getNavigationBadgeTooltip(): ?string
    {
        return 'Pembayaran menunggu konfirmasi';
    }

    public static function form(Schema $schema): Schema
    {
        return CostShareForm::configure($schema);
    }

    public static function table(Table $table): Table
    {
        return CostSharesTable::configure($table);
    }

    public static function getRelations(): array
    {
        return [
            //
        ];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListCostShares::route('/'),
            'create' => CreateCostShare::route('/create'),
            'edit' => EditCostShare::route('/{record}/edit'),
        ];
    }
}
