<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RideResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'driver' => [
                'id' => $this->driver->id,
                'name' => $this->driver->name,
                'rating' => $this->driver->rating,
                'trip_count' => $this->driver->trip_count,
                'vehicle_type' => $this->vehicle_type,
            ],
            'origin' => [
                'label' => $this->origin_label,
                'address' => $this->origin_address,
                'lat' => $this->origin_lat,
                'lng' => $this->origin_lng,
            ],
            'destination' => [
                'label' => $this->destination_label,
                'address' => $this->destination_address,
                'lat' => $this->destination_lat,
                'lng' => $this->destination_lng,
            ],
            'schedule' => $this->schedule,
            'schedule_days' => $this->schedule_days,
            'run_date' => $this->run_date?->toDateString(),
            'departure_time' => $this->departure_time,
            'seat_capacity' => $this->seat_capacity,
            'seats_available' => $this->seats_available,
            'fare_per_person' => $this->fare_per_person,
            'route' => [
                'distance_m' => $this->route_distance_m,
                'duration_s' => $this->route_duration_s,
                'coordinates' => $this->route_coordinates,
            ],
        ];
    }
}
