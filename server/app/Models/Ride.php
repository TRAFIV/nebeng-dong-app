<?php

namespace App\Models;

use App\Support\Schedule;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

#[Fillable([
    'driver_id', 'vehicle_type',
    'origin_label', 'origin_address', 'origin_lat', 'origin_lng',
    'destination_label', 'destination_address', 'destination_lat', 'destination_lng',
    'schedule', 'schedule_days', 'run_date', 'departure_time', 'seat_capacity', 'seats_available', 'fare_per_person',
    'route_coordinates', 'route_distance_m', 'route_duration_s', 'is_active',
])]
class Ride extends Model
{
    use HasFactory;

    public const KIND_ONCE = 'once';

    public const KIND_WEEKLY = 'weekly';

    public function driver(): BelongsTo
    {
        return $this->belongsTo(Driver::class);
    }

    public const PICKUP_TOLERANCE_METERS = 30;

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

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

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

    public function scheduleKind(): string
    {
        return $this->run_date === null ? self::KIND_WEEKLY : self::KIND_ONCE;
    }

    public function hasEnded(): bool
    {
        return $this->run_date !== null && $this->departsAt($this->run_date)->isPast();
    }

    public function openBookings(): HasMany
    {
        return $this->bookings()
            ->whereIn('status', [Booking::STATUS_WAITING, Booking::STATUS_ACCEPTED])
            ->where('trip_status', Booking::TRIP_SCHEDULED)
            ->whereDate('trip_date', '>=', today());
    }

    public function capacityBlocker(int $capacity): ?string
    {
        $fullest = $this->openBookings()
            ->where('status', Booking::STATUS_ACCEPTED)
            ->get(['trip_date', 'seats'])
            ->groupBy(fn (Booking $booking) => $booking->trip_date->toDateString())
            ->map(fn ($bookings) => (int) $bookings->sum('seats'))
            ->sortDesc();
        if ($fullest->isEmpty() || $fullest->first() <= $capacity) {
            return null;
        }
        $date = Carbon::parse($fullest->keys()->first())->translatedFormat('D, d M');

        return "Sudah ada {$fullest->first()} penumpang diterima untuk {$date}. Batalkan dulu pesanan yang tidak muat.";
    }

    public function runsOnDate(CarbonInterface $date): bool
    {
        if ($this->run_date !== null) {
            return $this->run_date->isSameDay($date);
        }

        return $this->schedule_days === null
            || $this->schedule_days === []
            || in_array($date->dayOfWeekIso, $this->schedule_days, true);
    }

    public function departsAt(CarbonInterface $date): CarbonInterface
    {
        return $date->copy()->startOfDay()->setTimeFromTimeString(str_replace('.', ':', $this->departure_time));
    }

    public function nextRunDate(): CarbonInterface
    {
        if ($this->run_date !== null) {
            return $this->run_date->copy();
        }

        $date = Carbon::today();
        for ($i = 0; $i < 7 && (! $this->runsOnDate($date) || $this->departsAt($date)->isPast()); $i++) {
            $date = $date->copy()->addDay();
        }

        return $date;
    }

    public static function fullOnNextRunIds(): array
    {
        return self::offered()->get()
            ->filter(fn (Ride $ride) => $ride->seatsLeftOn($ride->nextRunDate()) === 0)
            ->modelKeys();
    }

    protected static function booted(): void
    {
        static::saving(function (Ride $ride): void {
            $ride->vehicle_type ??= $ride->driver?->vehicle_type ?? Driver::VEHICLE_CAR;
            if ($ride->vehicle_type === Driver::VEHICLE_MOTOR) {
                $ride->seat_capacity = 1;
            }
            if ($ride->run_date !== null) {
                $ride->schedule_days = null;
                $ride->schedule = $ride->run_date->translatedFormat('D, d M');
            } elseif (is_array($ride->schedule_days) && $ride->schedule_days !== []) {
                $ride->schedule_days = Schedule::normalize($ride->schedule_days);
                $ride->schedule = Schedule::label($ride->schedule_days);
            }
        });
    }

    public function scopeRunsOn(Builder $query, CarbonInterface $date): void
    {
        $query->where(fn (Builder $query) => $query
            ->whereDate('run_date', $date)
            ->orWhere(fn (Builder $query) => $query
                ->whereNull('run_date')
                ->where(fn (Builder $query) => $query
                    ->whereNull('schedule_days')
                    ->orWhereJsonContains('schedule_days', $date->dayOfWeekIso))));
    }

    public function scopeNotEnded(Builder $query): void
    {
        $query->where(fn (Builder $query) => $query
            ->whereNull('run_date')
            ->orWhereDate('run_date', '>', today())
            ->orWhere(fn (Builder $query) => $query
                ->whereDate('run_date', today())
                ->where('departure_time', '>=', now()->format('H.i'))));
    }

    public function scopeEnded(Builder $query): void
    {
        $query->whereNotNull('run_date')->whereNot(fn (Builder $query) => $query->notEnded());
    }

    public function scopeOffered(Builder $query): void
    {
        $query->where('is_active', true)->notEnded();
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
            'run_date' => 'date:Y-m-d',
            'route_coordinates' => 'array',
            'route_distance_m' => 'integer',
            'route_duration_s' => 'integer',
            'is_active' => 'boolean',
        ];
    }
}
