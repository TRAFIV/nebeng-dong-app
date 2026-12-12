<?php

namespace Database\Factories;

use App\Models\CostShare;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<CostShare> Ongkos contoh Khatib Sulaiman → Unand. */
class CostShareFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'ride_id' => Ride::factory(),
            'booking_id' => null,
            'driver_name' => 'Taris Rafivdean',
            'origin' => 'Jl. Khatib Sulaiman',
            'destination' => 'Kampus Unand Limau Manis',
            'trip_date' => now()->addDay()->toDateString(),
            'trip_status' => CostShare::TRIP_SCHEDULED,
            'fare_per_person' => 5000,
            'passenger_count' => fake()->numberBetween(2, 4),
            'payment_status' => CostShare::PAYMENT_UNREPORTED,
            'declared_at' => null,
            'confirmed_at' => null,
        ];
    }

    /** Perjalanan sudah selesai, kemarin. */
    public function completed(): static
    {
        return $this->state([
            'trip_status' => CostShare::TRIP_COMPLETED,
            'trip_date' => now()->subDay()->toDateString(),
        ]);
    }

    /** Sudah dilaporkan "Sudah bayar", menunggu konfirmasi admin. */
    public function awaitingConfirmation(): static
    {
        return $this->completed()->state([
            'payment_status' => CostShare::PAYMENT_AWAITING_CONFIRMATION,
            'declared_at' => now(),
        ]);
    }

    /** Sudah dikonfirmasi admin — contoh hasil keputusan backend. */
    public function confirmed(): static
    {
        return $this->awaitingConfirmation()->state([
            'payment_status' => CostShare::PAYMENT_CONFIRMED,
            'confirmed_at' => now(),
        ]);
    }

    /** Ongkos belum diatur penyedia; tidak boleh dianggap gratis. */
    public function fareUnset(): static
    {
        return $this->state(['fare_per_person' => null]);
    }
}
