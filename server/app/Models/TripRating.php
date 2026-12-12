<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TripRating extends Model
{
    protected $fillable = ['trip_id', 'score', 'comment'];

    /** Setiap penilaian langsung masuk ke rata-rata pengemudinya. */
    protected static function booted(): void
    {
        static::created(fn (TripRating $rating) => $rating->trip?->driver?->addRating($rating->score));
    }

    protected function casts(): array
    {
        return ['score' => 'integer'];
    }

    public function trip(): BelongsTo
    {
        return $this->belongsTo(Trip::class);
    }
}
