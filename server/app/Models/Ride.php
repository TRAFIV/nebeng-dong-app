<?php

namespace App\Models;

use App\Support\Schedule;
use Carbon\CarbonInterface;
use Database\Factories\RideFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/** Rute tebengan yang diposting admin atas nama pengemudi (Modul 1). */
#[Fillable([
    'driver_id',
    'origin_label', 'origin_address', 'origin_lat', 'origin_lng',
    'destination_label', 'destination_address', 'destination_lat', 'destination_lng',
    'schedule', 'schedule_days', 'departure_time', 'seat_capacity', 'seats_available', 'fare_per_person',
    'route_coordinates', 'route_distance_m', 'route_duration_s', 'is_active',
])]
class Ride extends Model
{
    /** @use HasFactory<RideFactory> */
    use HasFactory;

    /** @return BelongsTo<Driver, $this> */
    public function driver(): BelongsTo
    {
        return $this->belongsTo(Driver::class);
    }

    /**
     * Titik jemput harus di jalan yang dilewati tebengan. Aplikasi menempelkan
     * pin ke jalur; sisanya hanya kelonggaran untuk pembulatan koordinat.
     */
    public const PICKUP_TOLERANCE_METERS = 30;

    /** Jarak lurus (meter) sebuah titik ke bagian jalur yang paling dekat. */
    public function metersFromRoute(float $lat, float $lng): float
    {
        $points = $this->route_coordinates ?? [];
        $scale = 6371000 * M_PI / 180;
        $lngScale = $scale * cos(deg2rad($lat));
        $nearest = INF;
        for ($i = 0; $i < count($points) - 1; $i++) {
            $ax = ($points[$i][0] - $lng) * $lngScale;
            $ay = ($points[$i][1] - $lat) * $scale;
            $dx = ($points[$i + 1][0] - $lng) * $lngScale - $ax;
            $dy = ($points[$i + 1][1] - $lat) * $scale - $ay;
            $squared = $dx * $dx + $dy * $dy;
            $t = $squared == 0.0 ? 0.0 : max(0.0, min(1.0, -($ax * $dx + $ay * $dy) / $squared));
            $nearest = min($nearest, hypot($ax + $t * $dx, $ay + $t * $dy));
        }

        return $nearest;
    }

    /** @return HasMany<Booking, $this> */
    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    /**
     * Sisa kursi rute pada tanggal [$date]: kapasitas dikurangi total kursi
     * pesanan berstatus `accepted` di tanggal itu. Pesanan `waiting`, `rejected`,
     * dan `cancelled` tidak mengurangi kuota.
     */
    public function seatsLeftOn(CarbonInterface|string $date): int
    {
        $dateString = $date instanceof CarbonInterface
            ? $date->toDateString()
            : Carbon::parse($date)->toDateString();

        $taken = (int) $this->bookings()
            ->where('status', Booking::STATUS_ACCEPTED)
            ->whereDate('trip_date', $dateString)
            ->sum('seats');

        return max(0, $this->seat_capacity - $taken);
    }

    /** Apakah rute beroperasi pada [$date] berdasarkan `schedule_days`. */
    public function runsOnDate(CarbonInterface $date): bool
    {
        return $this->schedule_days === null
            || $this->schedule_days === []
            || in_array($date->dayOfWeekIso, $this->schedule_days, true);
    }

    /** Waktu cabut rute ini pada [$date]; jam disimpan sebagai "07.30". */
    public function departsAt(CarbonInterface $date): CarbonInterface
    {
        return $date->copy()->startOfDay()->setTimeFromTimeString(str_replace('.', ':', $this->departure_time));
    }

    /** Tanggal jalan terdekat yang belum cabut; acuan bila tanggal tidak dipilih. */
    public function nextRunDate(): CarbonInterface
    {
        $date = Carbon::today();
        for ($i = 0; $i < 7 && (! $this->runsOnDate($date) || $this->departsAt($date)->isPast()); $i++) {
            $date = $date->copy()->addDay();
        }

        return $date;
    }

    /**
     * ID rute aktif yang kursinya habis pada tanggal jalan terdekat, untuk
     * tab "Kursi habis" dan Beranda admin.
     *
     * @return list<int>
     */
    public static function fullOnNextRunIds(): array
    {
        return self::where('is_active', true)->get()
            ->filter(fn (Ride $ride) => $ride->seatsLeftOn($ride->nextRunDate()) === 0)
            ->modelKeys();
    }

    /** Label jadwal selalu mengikuti hari yang dicentang admin. */
    protected static function booted(): void
    {
        static::saving(function (Ride $ride): void {
            if (is_array($ride->schedule_days) && $ride->schedule_days !== []) {
                $ride->schedule_days = Schedule::normalize($ride->schedule_days);
                $ride->schedule = Schedule::label($ride->schedule_days);
            }
        });
    }

    /** Rute yang jalan pada [date]; rute tanpa daftar hari tidak disaring. */
    public function scopeRunsOn(Builder $query, CarbonInterface $date): void
    {
        $query->where(fn (Builder $query) => $query
            ->whereNull('schedule_days')
            ->orWhereJsonContains('schedule_days', $date->dayOfWeekIso));
    }

    /**
     * Rute yang ditawarkan ke penumpang. Sisa kursi tidak disaring di sini
     * karena bergantung tanggal: pakai [seatsLeftOn]. Kolom `seats_available`
     * adalah angka manual lama dan tidak dipakai lagi.
     */
    public function scopeOffered(Builder $query): void
    {
        $query->where('is_active', true);
    }

    protected function casts(): array
    {
        return [
            'origin_lat' => 'float',
            'origin_lng' => 'float',
            'destination_lat' => 'float',
            'destination_lng' => 'float',
            'seat_capacity' => 'integer',
            'seats_available' => 'integer',
            'fare_per_person' => 'integer',
            'schedule_days' => 'array',
            'route_coordinates' => 'array',
            'route_distance_m' => 'integer',
            'route_duration_s' => 'integer',
            'is_active' => 'boolean',
        ];
    }
}
