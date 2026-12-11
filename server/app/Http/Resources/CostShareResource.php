<?php

namespace App\Http\Resources;

use App\Models\CostShare;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Bentuk JSON satu ongkos, persis docs/api/kontrak-api.md bagian 4.1.
 * Dibaca aplikasi oleh lib/features/costs/data/cost_share_json.dart.
 *
 * @mixin CostShare
 */
class CostShareResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'booking_id' => $this->booking_id,
            'ride_id' => $this->ride_id,
            'driver_name' => $this->driver_name,
            'origin' => $this->origin,
            'destination' => $this->destination,
            'trip_date' => $this->trip_date->toDateString(),
            // scheduled | completed
            'trip_status' => $this->trip_status,
            'fare_per_person' => $this->fare_per_person,
            'passenger_count' => $this->passenger_count,
            // unreported | awaiting_confirmation | confirmed
            'payment_status' => $this->payment_status,
            'declared_at' => $this->declared_at?->toIso8601String(),
            'confirmed_at' => $this->confirmed_at?->toIso8601String(),
        ];
    }
}
