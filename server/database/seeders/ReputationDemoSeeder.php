<?php

namespace Database\Seeders;

use App\Models\Ride;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Database\Seeder;
use RuntimeException;

/** Fixture lokal, bukan pengganti keputusan penerimaan pesanan. */
class ReputationDemoSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment(['local', 'testing'])) {
            throw new RuntimeException('Seeder reputasi hanya boleh dijalankan di lingkungan lokal atau tes.');
        }
        $passenger = User::where('role', User::ROLE_PASSENGER)->first();
        $ride = Ride::first();
        if (! $passenger || ! $ride) {
            throw new RuntimeException('Jalankan DatabaseSeeder dulu agar akun penumpang dan rute tersedia.');
        }
        Trip::firstOrCreate([
            'passenger_id' => $passenger->id, 'ride_id' => $ride->id, 'trip_date' => today()->toDateString(),
        ], [
            'driver_id' => $ride->driver_id,
            'origin' => $ride->origin_label, 'destination' => $ride->destination_label,
            'fare' => $ride->fare_per_person, 'status' => 'scheduled',
        ]);
    }
}
