<?php

namespace App\Filament\Resources\Passengers;

use App\Filament\Resources\Passengers\Pages\ListPassengers;
use App\Filament\Resources\Passengers\Tables\PassengersTable;
use App\Models\User;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

/**
 * Akun penumpang. Mereka mendaftar sendiri di aplikasi, jadi admin hanya
 * melihat dan membantu yang lupa kata sandi.
 */
class PassengerResource extends Resource
{
    protected static ?string $model = User::class;

    protected static ?string $slug = 'passengers';

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedAcademicCap;

    protected static ?string $modelLabel = 'penumpang';

    protected static ?string $pluralModelLabel = 'Penumpang';

    protected static ?int $navigationSort = 3;

    protected static string|\UnitEnum|null $navigationGroup = 'Perjalanan';

    protected static ?string $recordTitleAttribute = 'name';

    /** Akun admin tidak pernah muncul di sini. */
    public static function getEloquentQuery(): Builder
    {
        return parent::getEloquentQuery()->where('role', User::ROLE_PASSENGER);
    }

    public static function canCreate(): bool
    {
        return false;
    }

    public static function table(Table $table): Table
    {
        return PassengersTable::configure($table);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListPassengers::route('/'),
        ];
    }
}
