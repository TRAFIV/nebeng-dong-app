<?php

namespace App\Filament\Resources\Trips;

use App\Filament\Resources\Trips\Pages\ListTrips;
use App\Models\Trip;
use App\Models\User;
use App\Services\CompleteTrip;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Auth;

class TripResource extends Resource
{
    protected static ?string $model = Trip::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedStar;

    protected static ?string $pluralModelLabel = 'Perjalanan dan Penilaian';

    public static function canViewAny(): bool
    {
        return Auth::user() instanceof User && Auth::user()->isAdmin();
    }

    public static function canCreate(): bool
    {
        return false;
    }

    public static function canEdit(Model $record): bool
    {
        return false;
    }

    public static function canDelete(Model $record): bool
    {
        return false;
    }

    public static function table(Table $table): Table
    {
        return $table->columns([
            TextColumn::make('passenger.name')->label('Penumpang')->searchable(),
            TextColumn::make('driver.name')->label('Pengemudi'),
            TextColumn::make('trip_date')->label('Tanggal')->date()->sortable(),
            TextColumn::make('origin')->label('Dari'),
            TextColumn::make('destination')->label('Ke'),
            TextColumn::make('status')->label('Status')->badge(),
            TextColumn::make('rating.score')->label('Bintang'),
            TextColumn::make('rating.comment')->label('Komentar')->wrap(),
        ])->defaultSort('trip_date', 'desc')->recordActions([
            Action::make('complete')->label('Selesaikan perjalanan')->requiresConfirmation()
                ->visible(fn (Trip $record): bool => $record->status === 'scheduled')
                ->action(function (Trip $record): void {
                    $actor = Auth::user();
                    abort_unless($actor instanceof User, 403);
                    app(CompleteTrip::class)->handle($actor, $record);
                }),
        ]);
    }

    public static function getPages(): array
    {
        return ['index' => ListTrips::route('/')];
    }
}
