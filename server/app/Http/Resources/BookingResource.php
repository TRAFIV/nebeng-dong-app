<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'ride_id' => $this->ride_id,
            'cost_share_id' => $this->cost_share_id,
            'trip_id' => $this->trip_id,
            'rating_score' => $this->trip?->rating?->score,
            'driver' => [
                'name' => $this->driver_name,
                'rating' => $this->driver_rating,
                'trip_count' => $this->driver_trip_count,
                'vehicle_type' => $this->vehicle_type,
            ],
            'origin' => $this->origin,
            'destination' => $this->destination,
            'trip_date' => $this->trip_date->toDateString(),
            'departure_time' => $this->departure_time,
            'seats' => $this->seats,
            'fare_per_person' => $this->fare_per_person,
            'pickup_location' => $this->pickup_location,
            'pickup_lat' => $this->pickup_lat,
            'pickup_lng' => $this->pickup_lng,
            'note' => $this->note,
            'status' => $this->status,
            'trip_status' => $this->trip_status,
            'route' => $this->whenLoaded('ride', fn () => $this->ride?->route_coordinates === null ? null : [
                'distance_m' => $this->ride->route_distance_m,
                'duration_s' => $this->ride->route_duration_s,
                'coordinates' => $this->ride->route_coordinates,
            ]),
            'created_at' => $this->created_at?->toIso8601String(),
            'decided_at' => $this->decided_at?->toIso8601String(),
            'cancelled_at' => $this->cancelled_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
