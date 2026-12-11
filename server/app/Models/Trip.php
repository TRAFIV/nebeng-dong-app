<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Trip extends Model
{
    protected $fillable = ['passenger_id', 'ride_id', 'driver_id', 'trip_date', 'origin', 'destination', 'fare', 'status', 'completed_at'];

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
