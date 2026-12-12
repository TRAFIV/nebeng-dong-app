<?php

namespace Database\Factories;

use App\Models\Booking;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Booking> Pesanan contoh Khatib Sulaiman → Unand. */
class BookingFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'ride_id' => Ride::factory(),
            'cost_share_id' => null,
            'trip_id' => null,
            'trip_date' => now()->addDay()->toDateString(),
            'seats' => 1,
            'pickup_location' => 'Halte Trans Padang Ulak Karang',
            'pickup_lat' => -0.910215,
            'pickup_lng' => 100.355120,
            'note' => 'Pakai jaket hijau',
            'status' => Booking::STATUS_WAITING,
            'trip_status' => Booking::TRIP_SCHEDULED,
            'driver_name' => 'Taris Rafivdean',
            'driver_rating' => 4.8,
            'driver_trip_count' => 32,
            'vehicle_type' => 'car',
            'origin' => 'Jl. Khatib Sulaiman',
            'destination' => 'Kampus Unand Limau Manis',
            'departure_time' => '07.30',
            'fare_per_person' => 5000,
            'decided_at' => null,
            'cancelled_at' => null,
        ];
    }

    public function accepted(): static
    {
        return $this->state([
            'status' => Booking::STATUS_ACCEPTED,
            'decided_at' => now(),
        ]);
    }

    public function rejected(): static
    {
        return $this->state([
            'status' => Booking::STATUS_REJECTED,
            'decided_at' => now(),
        ]);
    }

    public function cancelled(): static
    {
        return $this->state([
            'status' => Booking::STATUS_CANCELLED,
            'cancelled_at' => now(),
        ]);
    }

    public function completed(): static
    {
        return $this->accepted()->state([
            'trip_status' => Booking::TRIP_COMPLETED,
            'trip_date' => now()->subDay()->toDateString(),
        ]);
    }
}
