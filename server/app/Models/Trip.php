<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Trip extends Model
{
    protected $fillable = ['passenger_id', 'ride_id', 'driver_id', 'trip_date', 'origin', 'destination', 'fare', 'status', 'completed_at'];

    /**
     * Perjalanan selesai menambah "sekian kali nebengin" pengemudi. Beberapa
     * penumpang di rute dan tanggal yang sama tetap dihitung satu perjalanan.
     */
    protected static function booted(): void
    {
        static::updated(function (Trip $trip): void {
            if (! $trip->wasChanged('status') || $trip->status !== 'completed') {
                return;
            }
            $alreadyCounted = self::where('ride_id', $trip->ride_id)
                ->whereDate('trip_date', $trip->trip_date)
                ->where('status', 'completed')
                ->whereKeyNot($trip->id)
                ->exists();
            if (! $alreadyCounted) {
                $trip->driver?->increment('trip_count');
            }
        });
    }

    protected function casts(): array
    {
        return ['trip_date' => 'date', 'completed_at' => 'datetime', 'fare' => 'integer'];
    }

    public function passenger(): BelongsTo
    {
        return $this->belongsTo(User::class, 'passenger_id');
    }

    public function ride(): BelongsTo
    {
        return $this->belongsTo(Ride::class);
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(Driver::class);
    }

    public function rating(): HasOne
    {
        return $this->hasOne(TripRating::class);
    }
}
