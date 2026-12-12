<?php

namespace App\Models;

use App\Exceptions\ConflictException;
use App\Services\BookingTripRecords;
use Database\Factories\BookingFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\DB;

/** Pesanan tebengan satu penumpang untuk satu rute dan tanggal (Modul 2). */
#[Fillable([
    'user_id', 'ride_id', 'cost_share_id', 'trip_id',
    'trip_date', 'seats', 'pickup_location', 'pickup_lat', 'pickup_lng', 'note',
    'status', 'trip_status',
    'driver_name', 'driver_rating', 'driver_trip_count', 'vehicle_type',
    'origin', 'destination', 'departure_time', 'fare_per_person',
    'decided_at', 'cancelled_at',
])]
class Booking extends Model
{
    /** @use HasFactory<BookingFactory> */
    use HasFactory;

    public const STATUS_WAITING = 'waiting';

    public const STATUS_ACCEPTED = 'accepted';

    public const STATUS_REJECTED = 'rejected';

    public const STATUS_CANCELLED = 'cancelled';

    public const TRIP_SCHEDULED = 'scheduled';

    public const TRIP_COMPLETED = 'completed';

    /** @return BelongsTo<User, $this> */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** @return BelongsTo<Ride, $this> */
    public function ride(): BelongsTo
    {
        return $this->belongsTo(Ride::class);
    }

    /** Pesanan milik satu penumpang saja. */
    public function scopeMine(Builder $query, User $user): void
    {
        $query->where('user_id', $user->id);
    }

    public function canCancel(): bool
    {
        return in_array($this->status, [self::STATUS_WAITING, self::STATUS_ACCEPTED], true)
            && $this->trip_status !== self::TRIP_COMPLETED;
    }

    /**
     * Admin menerima pesanan secara atomik dengan pemeriksaan kuota per tanggal
     * lewat [Ride::seatsLeftOn]. Melempar [ConflictException] bila kursi habis
     * atau pesanan sudah bukan `waiting`.
     *
     * @throws ConflictException
     */
    public function accept(): void
    {
        DB::transaction(function (): void {
            /** @var Ride $ride */
            $ride = Ride::query()->whereKey($this->ride_id)->lockForUpdate()->firstOrFail();
            /** @var self $fresh */
            $fresh = self::query()->whereKey($this->id)->lockForUpdate()->firstOrFail();

            if ($fresh->status !== self::STATUS_WAITING) {
                throw new ConflictException('Pesanan ini sudah diproses sebelumnya.');
            }

            if ($ride->seatsLeftOn($fresh->trip_date) < $fresh->seats) {
                throw new ConflictException('Kursi untuk tanggal ini sudah penuh.');
            }

            $fresh->update([
                'status' => self::STATUS_ACCEPTED,
                'decided_at' => now(),
            ]);
            // Perjalanan dan ongkos langsung ada, jadi admin tidak mencatat ulang.
            app(BookingTripRecords::class)->open($fresh);

            $this->refresh();
        });
    }

    /**
     * Penumpang membatalkan pesanan. Dikunci seperti [accept] supaya tidak
     * bertabrakan dengan admin yang sedang memproses pesanan yang sama.
     *
     * @throws ConflictException
     */
    public function cancel(): void
    {
        DB::transaction(function (): void {
            /** @var self $fresh */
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

    /**
     * Admin menolak pesanan yang masih menunggu.
     *
     * @throws ConflictException
     */
    public function reject(): void
    {
        DB::transaction(function (): void {
            /** @var self $fresh */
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
        ];
    }
}
