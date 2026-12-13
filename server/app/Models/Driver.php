<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\DB;

#[Fillable(['name', 'phone', 'vehicle_type', 'vehicle', 'rating', 'trip_count'])]
class Driver extends Model
{
    use HasFactory;

    public const VEHICLE_CAR = 'car';

    public const VEHICLE_MOTOR = 'motor';

    public const CAR_MAX_PASSENGERS = 6;

    public const VEHICLE_TYPES = [
        self::VEHICLE_CAR => 'Mobil',
        self::VEHICLE_MOTOR => 'Motor',
    ];

    public function rides(): HasMany
    {
        return $this->hasMany(Ride::class);
    }

    public function addRating(int $score): void
    {
        DB::transaction(function () use ($score): void {
            $driver = self::whereKey($this->id)->lockForUpdate()->firstOrFail();
            $count = $driver->rating_count;
            $total = $driver->rating_total;
            if ($count === 0 && $driver->rating > 0) {
                $count = max(1, $driver->trip_count);
                $total = $driver->rating * $count;
            }
            $driver->rating_count = $count + 1;
            $driver->rating_total = $total + $score;
            $driver->rating = round($driver->rating_total / $driver->rating_count, 1);
            $driver->save();
        });
        $this->refresh();
    }

    protected function casts(): array
    {
        return [
            'rating' => 'float',
            'rating_total' => 'float',
            'rating_count' => 'integer',
            'trip_count' => 'integer',
        ];
    }
}
