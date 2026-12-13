<?php

namespace App\Models;

use Database\Factories\CostShareFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** Ongkos satu penumpang untuk satu perjalanan (Modul 3). */
#[Fillable([
    'user_id', 'ride_id', 'booking_id',
    'driver_name', 'origin', 'destination',
    'trip_date', 'trip_status', 'fare_per_person', 'passenger_count',
    'payment_status', 'declared_at', 'confirmed_at',
])]
class CostShare extends Model
{
    /** @use HasFactory<CostShareFactory> */
    use HasFactory;

    public const TRIP_SCHEDULED = 'scheduled';

    public const TRIP_COMPLETED = 'completed';

    public const PAYMENT_UNREPORTED = 'unreported';

    public const PAYMENT_AWAITING_CONFIRMATION = 'awaiting_confirmation';

    public const PAYMENT_CONFIRMED = 'confirmed';

    /** Ongkos yang baru diatur sesudah selesai ikut masuk rekap perjalanan. */
    protected static function booted(): void
    {
        static::updated(function (CostShare $share): void {
            if ($share->wasChanged('fare_per_person')) {
                Trip::where('passenger_id', $share->user_id)
                    ->where('ride_id', $share->ride_id)
                    ->whereDate('trip_date', $share->trip_date)
                    ->update(['fare' => $share->fare_per_person ?? 0]);
            }
        });
    }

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

    /** Ongkos milik satu penumpang saja. */
    public function scopeMine(Builder $query, User $user): void
    {
        $query->where('user_id', $user->id);
    }

    protected function casts(): array
    {
        return [
            'trip_date' => 'date',
            'fare_per_person' => 'integer',
            'passenger_count' => 'integer',
            'declared_at' => 'datetime',
            'confirmed_at' => 'datetime',
        ];
    }
}
