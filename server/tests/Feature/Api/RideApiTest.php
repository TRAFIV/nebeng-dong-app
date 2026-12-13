<?php

namespace Tests\Feature\Api;

use App\Models\Booking;
use App\Models\Driver;
use App\Models\Ride;
use Database\Seeders\DemoSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** Modul 1 — contoh tes endpoint untuk modul lain. */
class RideApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_rides_follow_the_api_contract(): void
    {
        $driver = Driver::factory()->create([
            'name' => 'Taris Rafivdean',
            'phone' => '08123456789',
            'rating' => 4.8,
            'trip_count' => 32,
        ]);
        Ride::factory()->for($driver)->create();

        $response = $this->getJson('/api/v1/rides');

        $response->assertOk()
            ->assertJsonStructure(['data' => [[
                'id',
                'driver' => ['name', 'rating', 'trip_count', 'vehicle_type'],
                'origin' => ['label', 'address', 'lat', 'lng'],
                'destination' => ['label', 'address', 'lat', 'lng'],
                'schedule', 'schedule_days', 'run_date', 'departure_time', 'seat_capacity', 'seats_available', 'fare_per_person',
                'route' => ['distance_m', 'duration_s', 'coordinates'],
            ]]])
            ->assertJsonPath('data.0.driver.id', $driver->id)
            ->assertJsonPath('data.0.driver.name', 'Taris Rafivdean')
            ->assertJsonPath('data.0.driver.rating', 4.8)
            ->assertJsonPath('data.0.origin.lat', -0.9099249)
            ->assertJsonPath('data.0.departure_time', '07.30')
            ->assertJsonPath('data.0.driver.vehicle_type', 'car')
            ->assertJsonPath('data.0.schedule_days', [1, 2, 3, 4, 5])
            ->assertJsonPath('data.0.route.coordinates.0', [100.3548088, -0.9099249]);
        // Data pribadi pengemudi tidak pernah dikirim.
        $this->assertStringNotContainsString('08123456789', $response->getContent());
    }

    public function test_only_active_rides_with_free_seats_are_offered(): void
    {
        $offered = Ride::factory()->create();
        Ride::factory()->full()->create();
        Ride::factory()->inactive()->create();

        $this->getJson('/api/v1/rides')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $offered->id);
    }

    public function test_demo_seeder_matches_the_app_fixtures_and_can_run_twice(): void
    {
        $this->seed(DemoSeeder::class);
        $this->seed(DemoSeeder::class);

        $this->assertSame(4, Ride::count());
        // Belum ada pesanan, jadi semua rute contoh masih punya kursi.
        $this->getJson('/api/v1/rides')
            ->assertOk()
            ->assertJsonCount(4, 'data')
            ->assertJsonPath('data.0.driver.name', 'Taris Rafivdean')
            ->assertJsonPath('data.0.schedule', 'Senin–Jumat')
            ->assertJsonPath('data.0.schedule_days', [1, 2, 3, 4, 5]);
    }

    public function test_date_filter_keeps_only_rides_running_that_day(): void
    {
        $weekday = Ride::factory()->create(['schedule_days' => [1, 2, 3, 4, 5]]);
        $weekend = Ride::factory()->create(['schedule_days' => [6, 7]]);
        $unknown = Ride::factory()->create(['schedule' => 'Kalau sempat', 'schedule_days' => null]);

        // 20 Desember 2026 hari Minggu.
        $this->getJson('/api/v1/rides?date=2026-12-20')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonMissing(['id' => $weekday->id])
            ->assertJsonFragment(['id' => $weekend->id])
            ->assertJsonFragment(['id' => $unknown->id]);
        $this->assertSame('Sabtu, Minggu', $weekend->fresh()->schedule);
    }

    public function test_seats_are_counted_per_date_from_accepted_bookings(): void
    {
        $ride = Ride::factory()->create(['schedule_days' => [1, 2, 3, 4, 5, 6, 7], 'seat_capacity' => 2]);
        $today = today()->toDateString();
        $tomorrow = today()->addDay()->toDateString();
        Booking::factory()->for($ride)->accepted()->create(['trip_date' => $tomorrow]);
        // Yang masih menunggu belum mengambil kursi.
        Booking::factory()->for($ride)->create(['trip_date' => $tomorrow]);

        $this->getJson("/api/v1/rides?date={$today}")->assertJsonPath('data.0.seats_available', 2);
        $this->getJson("/api/v1/rides?date={$tomorrow}")->assertJsonPath('data.0.seats_available', 1);

        Booking::factory()->for($ride)->accepted()->create(['trip_date' => $tomorrow]);
        $this->getJson("/api/v1/rides?date={$tomorrow}")->assertJsonCount(0, 'data');
        // Tanpa tanggal: tanggal jalan terdekat (hari ini) masih kosong.
        $this->getJson('/api/v1/rides')->assertJsonPath('data.0.seats_available', 2);
    }

    public function test_invalid_date_is_rejected_in_indonesian(): void
    {
        $this->getJson('/api/v1/rides?date=25-11-2026')
            ->assertUnprocessable()
            ->assertJsonPath('errors.date.0', 'Tanggal harus berformat TTTT-BB-HH, contoh 2026-11-25.');
    }

    public function test_one_off_ride_only_shows_on_its_date_until_it_leaves(): void
    {
        $weekly = Ride::factory()->create(['schedule_days' => [1, 2, 3, 4, 5, 6, 7], 'departure_time' => '09.00']);
        $once = Ride::factory()->once('2026-12-16')->create(['departure_time' => '07.30']);
        $ids = fn (string $query = '') => $this->getJson('/api/v1/rides'.$query)->assertOk()->json('data.*.id');

        $this->assertSame([$weekly->id], $ids('?date=2026-12-15'));
        $this->assertSame([$once->id, $weekly->id], $ids('?date=2026-12-16'));
        // Hari yang sama minggu depan tidak ikut: ini bukan jadwal rutin.
        $this->assertSame([$weekly->id], $ids('?date=2026-12-23'));
        $this->getJson('/api/v1/rides?date=2026-12-16')
            ->assertJsonPath('data.0.run_date', '2026-12-16')
            ->assertJsonPath('data.0.schedule', 'Rab, 16 Des')
            ->assertJsonPath('data.0.schedule_days', null)
            ->assertJsonPath('data.1.run_date', null);

        $this->travelTo('2026-12-16 07:29');
        $this->assertSame([$once->id, $weekly->id], $ids());
        $this->assertFalse($once->hasEnded());
        $this->travelTo('2026-12-16 07:31');
        $this->assertSame([$weekly->id], $ids());
        $this->assertSame([$weekly->id], $ids('?date=2026-12-16'));
        $this->assertTrue($once->hasEnded());
        $this->assertSame([$once->id], Ride::ended()->pluck('id')->all());
    }
}
