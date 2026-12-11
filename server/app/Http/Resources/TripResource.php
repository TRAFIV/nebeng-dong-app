<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TripResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'passenger_id' => $this->passenger_id,
            'driver' => ['id' => $this->driver_id, 'name' => $this->driver->name],
            'origin' => $this->origin,
            'destination' => $this->destination,
            'trip_date' => $this->trip_date->toDateString(),
            'status' => $this->status,
            'fare' => $this->fare,
            'rating' => $this->rating === null ? null : [
                'score' => $this->rating->score, 'comment' => $this->rating->comment,
            ],
        ];
    }
}
