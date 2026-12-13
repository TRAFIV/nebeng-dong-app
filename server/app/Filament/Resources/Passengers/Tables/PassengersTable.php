<?php

namespace App\Filament\Resources\Passengers\Tables;

use App\Models\Booking;
use App\Models\User;
use Filament\Actions\Action;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;

class PassengersTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('name')
                    ->label('Nama')
                    ->description(fn (User $record) => $record->email)
                    ->weight('semibold')
                    ->wrap()
                    ->searchable(['name', 'email']),
                TextColumn::make('bookings_count')
                    ->label('Pesanan')
                    ->counts('bookings')
                    ->badge()
                    ->color(fn (int $state) => $state === 0 ? 'gray' : 'primary')
                    ->sortable(),
                TextColumn::make('finished_count')
                    ->label('Selesai')
                    ->counts(['bookings as finished_count' => fn (Builder $query) => $query->where('trip_status', Booking::TRIP_COMPLETED)])
                    ->suffix('x')
                    ->sortable()
                    ->visibleFrom('md'),
                TextColumn::make('created_at')
                    ->label('Terdaftar')
                    ->formatStateUsing(fn (User $record) => $record->created_at->translatedFormat('d M Y'))
                    ->description(fn (User $record) => 'Jam '.$record->created_at->format('H.i'))
                    ->sortable()
                    ->visibleFrom('md'),
            ])
            ->defaultSort('created_at', 'desc')
            ->recordActions([
                Action::make('resetPassword')
                    ->label('Ganti kata sandi')
                    ->icon(Heroicon::OutlinedKey)
                    ->color('gray')
                    ->modalHeading(fn (User $record) => "Ganti kata sandi {$record->name}?")
                    ->modalDescription('Pakai kalau penumpangnya lupa. Aplikasinya keluar dari semua HP, lalu dia masuk lagi dengan kata sandi baru ini.')
                    ->modalSubmitActionLabel('Ganti kata sandi')
                    ->modalWidth('md')
                    ->schema([
                        TextInput::make('password')
                            ->label('Kata sandi baru')
                            ->password()
                            ->revealable()
                            ->autocomplete('new-password')
                            ->required()
                            ->minLength(8)
                            ->maxLength(72)
                            ->helperText('Minimal 8 karakter. Sampaikan langsung ke penumpangnya.')
                            ->validationMessages([
                                'required' => 'Kata sandi baru wajib diisi.',
                                'min' => 'Kata sandi minimal 8 karakter.',
                                'max' => 'Kata sandi maksimal 72 karakter.',
                            ]),
                    ])
                    ->action(function (User $record, array $data): void {
                        DB::transaction(function () use ($record, $data): void {
                            $record->update(['password' => $data['password']]);
                            // Sesi lama tidak boleh tetap terbuka dengan kata sandi lama.
                            $record->tokens()->delete();
                        });
                        Notification::make()
                            ->title('Kata sandi diganti')
                            ->body("Beri tahu {$record->name}, ya.")
                            ->success()
                            ->send();
                    }),
            ])
            ->emptyStateIcon(Heroicon::OutlinedAcademicCap)
            ->emptyStateHeading('Belum ada penumpang')
            ->emptyStateDescription('Akun muncul di sini setelah mahasiswa mendaftar dari aplikasi.');
    }
}
