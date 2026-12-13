<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class DriverFactory extends Factory
{
    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'phone' => fake()->phoneNumber(),
            'vehicle_type' => 'car',
            'vehicle' => 'Avanza putih BA 1234 XY',
            'rating' => 4.5,
            'trip_count' => 10,
        ];
    }

    public function motor(): static
    {
        return $this->state(['vehicle_type' => 'motor', 'vehicle' => 'Beat merah']);
    }
}
