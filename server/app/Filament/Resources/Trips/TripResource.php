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

    protected static ?string $modelLabel = 'perjalanan';

    protected static ?string $pluralModelLabel = 'Perjalanan dan Penilaian';

    protected static ?string $navigationLabel = 'Perjalanan';

    protected static string|\UnitEnum|null $navigationGroup = 'Perjalanan';

    protected static ?int $navigationSort = 3;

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
            TextColumn::make('passenger.name')->label('Penumpang')
                ->description(fn (Trip $record) => $record->trip_date?->translatedFormat('D, d M Y'))
                ->weight('semibold')->searchable(),
            TextColumn::make('origin')->label('Rute')
                ->formatStateUsing(fn (Trip $record) => "{$record->origin} → {$record->destination}")
                ->description(fn (Trip $record) => 'Pengemudi: '.($record->driver?->name ?? '-'))
                ->wrap()->extraAttributes(['class' => 'nd-route-col']),
            TextColumn::make('status')->label('Status')->badge()
                ->formatStateUsing(fn (string $state) => $state === 'completed' ? 'Selesai' : 'Dijadwalkan')
                ->icon(fn (string $state) => $state === 'completed' ? Heroicon::OutlinedCheckCircle : Heroicon::OutlinedClock)
                ->color(fn (string $state) => $state === 'completed' ? 'success' : 'gray'),
            TextColumn::make('rating.score')->label('Penilaian')
                ->formatStateUsing(fn ($state) => str_repeat('⭐', (int) $state))
                ->description(fn (Trip $record) => $record->rating?->comment ?: null)
                ->placeholder('Belum dinilai')
                ->wrap(),
        ])->defaultSort('trip_date', 'desc')
            ->emptyStateIcon(Heroicon::OutlinedStar)
            ->emptyStateHeading('Belum ada perjalanan')
            ->emptyStateDescription('Perjalanan muncul setelah pesanan penumpang diterima.')
            ->recordActions([
                Action::make('complete')->label('Selesaikan')->icon(Heroicon::OutlinedFlag)->color('gray')
                    ->requiresConfirmation()
                    ->modalHeading('Selesaikan perjalanan?')
                    ->modalDescription('Penumpang akan diberi tahu dan bisa menilai pengemudi.')
                    ->modalSubmitActionLabel('Selesaikan')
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
