<?php

namespace App\Models;

use App\Exceptions\ConflictException;
use App\Services\BookingTripRecords;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\DB;

#[Fillable([
    'user_id', 'ride_id', 'cost_share_id', 'trip_id',
    'trip_date', 'seats', 'pickup_location', 'pickup_lat', 'pickup_lng', 'note',
    'status', 'trip_status',
    'driver_name', 'driver_rating', 'driver_trip_count', 'vehicle_type',
    'origin', 'destination', 'departure_time', 'fare_per_person',
    'decided_at', 'cancelled_at', 'reminded_at',
])]
class Booking extends Model
{
    use HasFactory;

    public const STATUS_WAITING = 'waiting';

    public const STATUS_ACCEPTED = 'accepted';

    public const STATUS_REJECTED = 'rejected';

    public const STATUS_CANCELLED = 'cancelled';

    public const TRIP_SCHEDULED = 'scheduled';

    public const TRIP_COMPLETED = 'completed';

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function ride(): BelongsTo
    {
        return $this->belongsTo(Ride::class);
    }

    public function trip(): BelongsTo
    {
        return $this->belongsTo(Trip::class);
    }

    public function departureAt(): CarbonInterface
    {
        return $this->trip_date->copy()->startOfDay()
            ->setTimeFromTimeString(str_replace('.', ':', $this->departure_time));
    }

    public function hasDeparted(): bool
    {
        return $this->departureAt()->isPast();
    }

    public function scopeMine(Builder $query, User $user): void
    {
        $query->where('user_id', $user->id);
    }

    public function acceptBlocker(): ?string
    {
        return match (true) {
            $this->status !== self::STATUS_WAITING => 'Pesanan ini sudah diproses sebelumnya.',
            $this->hasDeparted() => 'Jam berangkatnya sudah lewat, jadi pesanan ini hanya bisa ditolak.',
            $this->ride->seatsLeftOn($this->trip_date) < $this->seats => 'Kursi untuk tanggal ini sudah penuh.',
            default => null,
        };
    }

    public function accept(): void
    {
        DB::transaction(function (): void {
            $ride = Ride::query()->whereKey($this->ride_id)->lockForUpdate()->firstOrFail();
            $fresh = self::query()->whereKey($this->id)->lockForUpdate()->firstOrFail();

            $fresh->setRelation('ride', $ride);
            $blocker = $fresh->acceptBlocker();
            if ($blocker !== null) {
                throw new ConflictException($blocker);
            }

            $fresh->update([
                'status' => self::STATUS_ACCEPTED,
                'decided_at' => now(),
            ]);
            app(BookingTripRecords::class)->open($fresh);

            $this->refresh();
        });
    }

    public function cancel(bool $byAdmin = false): void
    {
        DB::transaction(function () use ($byAdmin): void {
            $fresh = self::query()->whereKey($this->id)->lockForUpdate()->firstOrFail();

            if ($fresh->trip_status === self::TRIP_COMPLETED) {
                throw new ConflictException('Perjalanan sudah selesai, pesanan tidak bisa dibatalkan.');
            }
            if ($fresh->status === self::STATUS_REJECTED) {
                throw new ConflictException('Pesanan yang ditolak tidak bisa dibatalkan.');
            }
            if ($fresh->status === self::STATUS_CANCELLED) {
                throw new ConflictException('Pesanan ini sudah dibatalkan.');
            }

            $wasAccepted = $fresh->status === self::STATUS_ACCEPTED;
            if ($wasAccepted && ! $byAdmin && $fresh->hasDeparted()) {
                throw new ConflictException('Tebengannya sudah berangkat, jadi tidak bisa dibatalkan lagi.');
            }
            $fresh->update([
                'status' => self::STATUS_CANCELLED,
                'cancelled_at' => now(),
            ]);
            if ($wasAccepted) {
                app(BookingTripRecords::class)->close($fresh);
            }

            $this->refresh();
        });
    }

    public function reject(): void
    {
        DB::transaction(function (): void {
            $fresh = self::query()->whereKey($this->id)->lockForUpdate()->firstOrFail();

            if ($fresh->status !== self::STATUS_WAITING) {
                throw new ConflictException('Pesanan ini sudah diproses sebelumnya.');
            }

            $fresh->update([
                'status' => self::STATUS_REJECTED,
                'decided_at' => now(),
            ]);

            $this->refresh();
        });
    }

    protected function casts(): array
    {
        return [
            'trip_date' => 'date',
            'seats' => 'integer',
            'cost_share_id' => 'integer',
            'trip_id' => 'integer',
            'pickup_lat' => 'float',
            'pickup_lng' => 'float',
            'driver_rating' => 'float',
            'driver_trip_count' => 'integer',
            'fare_per_person' => 'integer',
            'decided_at' => 'datetime',
            'cancelled_at' => 'datetime',
            'reminded_at' => 'datetime',
        ];
    }
}
