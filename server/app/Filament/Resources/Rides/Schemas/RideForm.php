<?php

namespace App\Filament\Resources\Rides\Schemas;

use App\Models\Driver;
use App\Models\Ride;
use App\Services\RoadRouting;
use App\Support\Schedule;
use Closure;
use Filament\Actions\Action;
use Filament\Forms\Components\CheckboxList;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\TimePicker;
use Filament\Forms\Components\Toggle;
use Filament\Forms\Components\ToggleButtons;
use Filament\Notifications\Notification;
use Filament\Schemas\Components\Actions;
use Filament\Schemas\Components\Grid;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Components\Utilities\Get;
use Filament\Schemas\Components\Utilities\Set;
use Filament\Schemas\Components\View;
use Filament\Schemas\Components\Wizard\Step;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Illuminate\Support\Carbon;
use RuntimeException;

/**
 * Form "Posting Rute" admin atas nama pengemudi (Modul 1).
 *
 * Bagian yang sama dipakai dua cara: wizard 4 langkah saat membuat rute
 * ({@see steps()}) dan bagian bertumpuk saat mengubah rute ({@see configure()}).
 */
class RideForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('Pengemudi dan jadwal')
                    ->icon(Heroicon::OutlinedCalendarDays)
                    ->columns(2)
                    ->columnSpanFull()
                    ->schema(self::driverAndSchedule()),
                Grid::make(['default' => 1, 'lg' => 2])
                    ->columnSpanFull()
                    ->schema([
                        self::placeSection('origin'),
                        self::placeSection('destination'),
                    ]),
                Section::make('Kendaraan dan ongkos')
                    ->icon(Heroicon::OutlinedTicket)
                    ->columns(2)
                    ->columnSpanFull()
                    ->schema(self::seatsAndFare()),
                Section::make('Jalur jalan')
                    ->icon(Heroicon::OutlinedMap)
                    ->columnSpanFull()
                    ->schema(self::route()),
            ]);
    }

    /** Langkah wizard halaman "Buat rute". */
    public static function steps(): array
    {
        return [
            Step::make('Pengemudi dan jadwal')
                ->icon(Heroicon::OutlinedCalendarDays)
                ->columns(2)
                ->schema(self::driverAndSchedule()),
            Step::make('Asal dan tujuan')
                ->icon(Heroicon::OutlinedMapPin)
                ->schema([
                    Grid::make(['default' => 1, 'lg' => 2])->schema([
                        self::placeSection('origin'),
                        self::placeSection('destination'),
                    ]),
                ]),
            Step::make('Kendaraan dan ongkos')
                ->icon(Heroicon::OutlinedTicket)
                ->columns(2)
                ->schema(self::seatsAndFare()),
            Step::make('Cek jalur')
                ->icon(Heroicon::OutlinedMap)
                ->schema(self::route()),
        ];
    }

    private static function driverAndSchedule(): array
    {
        return [
            Select::make('driver_id')
                ->label('Pengemudi')
                ->relationship('driver', 'name')
                ->getOptionLabelFromRecordUsing(
                    fn (Driver $record) => ($record->vehicle_type === Driver::VEHICLE_MOTOR ? '🏍️ ' : '🚗 ').$record->name,
                )
                ->searchable()
                ->preload()
                ->live()
                // Ikut kendaraan yang biasa dipakai; bisa diganti di bagian kendaraan.
                ->afterStateUpdated(function (Get $get, Set $set, mixed $state): void {
                    $vehicle = Driver::find($state)?->vehicle_type;
                    if ($vehicle !== null && $vehicle !== $get('vehicle_type')) {
                        $set('vehicle_type', $vehicle);
                        self::fitSeats($set, $vehicle);
                    }
                })
                ->required()
                ->helperText('Belum ada pengemudinya? Tambahkan dulu di menu Pengemudi.'),
            ToggleButtons::make('schedule_kind')
                ->label('Jenis tebengan')
                ->options([
                    Ride::KIND_ONCE => 'Sekali jalan',
                    Ride::KIND_WEEKLY => 'Rutin tiap minggu',
                ])
                ->icons([
                    Ride::KIND_ONCE => Heroicon::OutlinedCalendar,
                    Ride::KIND_WEEKLY => Heroicon::OutlinedArrowPath,
                ])
                ->default(Ride::KIND_ONCE)
                ->inline()
                ->live()
                ->required()
                ->disabled(self::scheduleLocked(...))
                ->helperText(fn (Get $get, ?Ride $record) => match (true) {
                    self::scheduleLocked($record) => 'Sudah ada pesanan, jadi jenis dan tanggalnya dikunci.',
                    $get('schedule_kind') === Ride::KIND_WEEKLY => 'Muncul lagi tiap minggu pada hari yang dicentang.',
                    default => 'Untuk satu tanggal saja, lalu hilang sendiri dari aplikasi.',
                }),
            DatePicker::make('run_date')
                ->label('Tanggal berangkat')
                ->visible(fn (Get $get) => $get('schedule_kind') === Ride::KIND_ONCE)
                ->disabled(self::scheduleLocked(...))
                ->native(false)
                ->displayFormat('l, d F Y')
                ->firstDayOfWeek(1)
                ->closeOnDateSelection()
                ->default(fn () => today()->toDateString())
                ->minDate(fn (?Ride $record) => $record?->run_date?->isPast() ? $record->run_date : today())
                ->required()
                ->helperText('Penumpang bisa memesan mulai 7 hari sebelumnya.')
                ->validationMessages([
                    'required' => 'Pilih tanggal berangkatnya.',
                    'after_or_equal' => 'Tanggalnya sudah lewat.',
                ]),
            TimePicker::make('departure_time')
                ->label('Jam cabut')
                ->seconds(false)
                ->required()
                // Disimpan sebagai "07.30" (format kontrak API); form memakai "07:30"
                // (diubah di EditRide::mutateFormDataBeforeFill sebelum TimePicker membacanya).
                ->dehydrateStateUsing(fn (?string $state) => $state === null ? null : str_replace(':', '.', substr($state, 0, 5)))
                ->regex('/^([01]\d|2[0-3]):[0-5]\d(:00)?$/')
                ->rule(fn (Get $get, ?Ride $record): Closure => function (string $attribute, mixed $value, Closure $fail) use ($get, $record): void {
                    if ($get('schedule_kind') !== Ride::KIND_ONCE || blank($get('run_date')) || blank($value)) {
                        return;
                    }
                    $departure = Carbon::parse($get('run_date'))
                        ->setTimeFromTimeString(str_replace('.', ':', substr($value, 0, 5)));
                    // Tebengan lama yang sudah lewat tetap bisa disunting.
                    $unchanged = $record?->run_date !== null
                        && $departure->equalTo($record->departsAt($record->run_date));
                    if ($departure->isPast() && ! $unchanged) {
                        $fail('Jam itu sudah lewat. Pilih jam atau tanggal lain.');
                    }
                })
                ->validationMessages(['regex' => 'Pilih jam seperti 07:30.']),
            CheckboxList::make('schedule_days')
                ->label('Hari jalan')
                ->options(Schedule::DAYS)
                ->visible(fn (Get $get) => $get('schedule_kind') === Ride::KIND_WEEKLY)
                ->default([1, 2, 3, 4, 5])
                ->columns(['default' => 2, 'sm' => 4, 'lg' => 7])
                ->columnSpanFull()
                ->bulkToggleable()
                ->required()
                ->validationMessages(['required' => 'Pilih minimal satu hari.']),
            Toggle::make('is_active')
                ->label('Tampilkan di aplikasi')
                ->helperText('Matikan untuk menyembunyikan rute tanpa menghapusnya.')
                ->default(true)
                ->columnSpanFull(),
        ];
    }

    /** Tanggal pesanan yang sudah masuk tidak boleh berubah diam-diam. */
    private static function scheduleLocked(?Ride $record): bool
    {
        return $record?->openBookings()->exists() ?? false;
    }

    /**
     * Dipanggil halaman Buat/Ubah sebelum menyimpan: hanya salah satu jadwal
     * yang dipakai, jadi yang lain dikosongkan.
     */
    public static function withSchedule(array $data): array
    {
        $kind = $data['schedule_kind'] ?? null;
        unset($data['schedule_kind']);

        return match ($kind) {
            Ride::KIND_ONCE => [...$data, 'schedule_days' => null],
            Ride::KIND_WEEKLY => [...$data, 'run_date' => null],
            // Jadwalnya dikunci: biarkan seperti semula.
            default => $data,
        };
    }

    /** Asal atau tujuan: cari/klik di peta, lalu nama dan koordinat terisi sendiri. */
    private static function placeSection(string $prefix): Section
    {
        $isOrigin = $prefix === 'origin';

        return Section::make($isOrigin ? 'Asal' : 'Tujuan')
            ->icon(Heroicon::OutlinedMapPin)
            ->iconColor($isOrigin ? 'primary' : 'success')
            ->description($isOrigin ? 'Tempat pengemudi mulai jalan.' : 'Tempat pengemudi berhenti.')
            ->columns(2)
            ->schema([
                View::make('filament.admin.location-picker')
                    ->viewData([
                        'prefix' => $prefix,
                        'title' => $isOrigin ? 'asal' : 'tujuan',
                        'color' => $isOrigin ? '#E9461D' : '#1E8A5A',
                        'placeholder' => $isOrigin ? 'Cari tempat asal, mis. Jl. Khatib Sulaiman' : 'Cari tujuan, mis. Kampus Unand',
                    ])
                    ->columnSpanFull(),
                TextInput::make("{$prefix}_label")
                    ->label('Nama tempat')
                    ->helperText('Nama yang dilihat penumpang.')
                    ->required()
                    ->maxLength(255),
                TextInput::make("{$prefix}_address")
                    ->label('Alamat')
                    ->maxLength(255),
                TextInput::make("{$prefix}_lat")
                    ->label('Lintang')
                    ->numeric()
                    ->minValue(-90)
                    ->maxValue(90)
                    ->required()
                    ->validationMessages(['required' => 'Pilih titik di peta dulu.']),
                TextInput::make("{$prefix}_lng")
                    ->label('Bujur')
                    ->numeric()
                    ->minValue(-180)
                    ->maxValue(180)
                    ->required()
                    ->validationMessages(['required' => 'Pilih titik di peta dulu.']),
            ]);
    }

    /** Motor selalu 1 kursi; kembali ke mobil berarti kapasitasnya diisi lagi. */
    private static function fitSeats(Set $set, ?string $vehicle): void
    {
        $set('seat_capacity', $vehicle === Driver::VEHICLE_MOTOR ? 1 : null);
    }

    private static function seatsAndFare(): array
    {
        return [
            ToggleButtons::make('vehicle_type')
                ->label('Kendaraan')
                ->options([
                    Driver::VEHICLE_CAR => '🚗 Mobil',
                    Driver::VEHICLE_MOTOR => '🏍️ Motor',
                ])
                ->default(Driver::VEHICLE_CAR)
                ->inline()
                ->live()
                ->afterStateUpdated(fn (Set $set, ?string $state) => self::fitSeats($set, $state))
                ->required()
                ->helperText('Hanya untuk tebengan ini. Penumpang yang sudah memesan dikabari kalau diganti.'),
            TextInput::make('seat_capacity')
                ->label('Kapasitas kursi')
                ->readOnly(fn (Get $get) => $get('vehicle_type') === Driver::VEHICLE_MOTOR)
                ->helperText(fn (Get $get) => $get('vehicle_type') === Driver::VEHICLE_MOTOR
                    ? 'Motor hanya muat 1 penumpang.'
                    : 'Tanpa pengemudi. Mobil 5 kursi isi 4, mobil 7 kursi isi 6.')
                ->integer()
                ->minValue(1)
                ->maxValue(Driver::CAR_MAX_PASSENGERS)
                ->validationMessages(['max' => 'Mobil paling banyak muat '.Driver::CAR_MAX_PASSENGERS.' penumpang.'])
                ->required()
                ->suffix('kursi')
                ->rule(fn (Get $get, ?Ride $record): Closure => function (string $attribute, mixed $value, Closure $fail) use ($get, $record): void {
                    if ($get('vehicle_type') === Driver::VEHICLE_MOTOR && (int) $value > 1) {
                        $fail('Motor hanya muat 1 penumpang.');
                    } elseif (($blocker = $record?->capacityBlocker((int) $value)) !== null) {
                        $fail($blocker);
                    }
                }),
            TextInput::make('fare_per_person')
                ->label('Ongkos per orang')
                ->prefix('Rp')
                ->integer()
                ->minValue(0)
                ->placeholder('Belum ditentukan')
                ->helperText('Kosongkan kalau ongkosnya belum ditentukan.')
                // Kolom memakai 0 untuk "belum diatur"; form menampilkannya kosong.
                ->formatStateUsing(fn ($state) => (int) $state === 0 ? null : $state)
                ->dehydrateStateUsing(fn ($state) => blank($state) ? 0 : (int) $state),
        ];
    }

    private static function route(): array
    {
        return [
            View::make('filament.admin.route-preview'),
            Actions::make([
                Action::make('hitungJalur')
                    ->label('Hitung jalur')
                    ->icon(Heroicon::OutlinedArrowPath)
                    ->color('gray')
                    ->action(function (Get $get, Set $set): void {
                        try {
                            $route = self::routeFrom($get);
                        } catch (RuntimeException $error) {
                            Notification::make()->title($error->getMessage())->danger()->send();

                            return;
                        }
                        $set('route_coordinates', json_encode($route['coordinates']));
                        $set('route_distance_m', $route['distance_m']);
                        $set('route_duration_s', $route['duration_s']);
                        Notification::make()
                            ->title('Jalur dihitung: '.number_format($route['distance_m'] / 1000, 1, ',', '.').' km')
                            ->success()
                            ->send();
                    }),
            ]),
            Section::make('Detail teknis')
                ->description('Terisi otomatis. Ubah hanya kalau perlu.')
                ->collapsible()
                ->collapsed()
                ->compact()
                ->columns(2)
                ->schema([
                    Textarea::make('route_coordinates')
                        ->label('Koordinat jalur (GeoJSON [lng, lat])')
                        ->helperText('Kosongkan supaya dihitung ulang dari asal dan tujuan saat disimpan.')
                        ->rows(3)
                        ->columnSpanFull()
                        // Kolom disimpan sebagai array; form menampilkannya sebagai teks JSON.
                        ->formatStateUsing(fn ($state) => is_array($state) ? json_encode($state) : $state)
                        ->dehydrateStateUsing(fn (?string $state) => json_decode((string) $state, true))
                        ->rule(fn () => function (string $attribute, mixed $value, Closure $fail): void {
                            if (filled($value) && ! self::validCoordinates($value)) {
                                $fail('Isi daftar minimal 2 titik [lng, lat] dalam format JSON.');
                            }
                        }),
                    TextInput::make('route_distance_m')
                        ->label('Jarak')
                        ->suffix('meter')
                        ->integer()
                        ->minValue(1),
                    TextInput::make('route_duration_s')
                        ->label('Durasi')
                        ->suffix('detik')
                        ->integer()
                        ->minValue(0),
                ]),
        ];
    }

    /**
     * Jalur dari koordinat asal/tujuan di form.
     *
     * @return array{coordinates: list<array{0: float, 1: float}>, distance_m: int, duration_s: int}
     *
     * @throws RuntimeException
     */
    public static function routeFrom(Get|array $data): array
    {
        $value = fn (string $key) => is_array($data) ? ($data[$key] ?? null) : $data($key);
        foreach (['origin_lat', 'origin_lng', 'destination_lat', 'destination_lng'] as $key) {
            if (! is_numeric($value($key))) {
                throw new RuntimeException('Isi lintang dan bujur asal serta tujuan dulu.');
            }
        }

        return app(RoadRouting::class)->between(
            (float) $value('origin_lat'),
            (float) $value('origin_lng'),
            (float) $value('destination_lat'),
            (float) $value('destination_lng'),
        );
    }

    /**
     * Dipanggil halaman Buat/Ubah sebelum menyimpan: jalur kosong dihitung
     * otomatis. Gagal = notifikasi dan penyimpanan dibatalkan.
     */
    public static function withRoute(array $data): ?array
    {
        if (filled($data['route_coordinates'] ?? null)
            && filled($data['route_distance_m'] ?? null)
            && filled($data['route_duration_s'] ?? null)) {
            return $data;
        }
        try {
            $route = self::routeFrom($data);
        } catch (RuntimeException $error) {
            Notification::make()
                ->title('Jalur belum bisa dihitung')
                ->body($error->getMessage())
                ->danger()
                ->send();

            return null;
        }

        return [
            ...$data,
            'route_coordinates' => $route['coordinates'],
            'route_distance_m' => $route['distance_m'],
            'route_duration_s' => $route['duration_s'],
        ];
    }

    public static function validCoordinates(mixed $value): bool
    {
        $points = is_string($value) ? json_decode($value, true) : $value;
        if (! is_array($points) || count($points) < 2) {
            return false;
        }
        foreach ($points as $point) {
            if (! is_array($point) || count($point) !== 2
                || ! is_numeric($point[0]) || ! is_numeric($point[1])
                || abs($point[0]) > 180 || abs($point[1]) > 90) {
                return false;
            }
        }

        return true;
    }
}
