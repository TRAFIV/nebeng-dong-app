<?php

namespace Tests\Feature\Api;

use App\Models\Driver;
use App\Models\Ride;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DriverRatingTest extends TestCase
{
    use RefreshDatabase;

    private function review(Driver $driver, User $passenger, int $score, string $comment = ''): void
    {
        $ride = Ride::factory()->for($driver)->create();
        $trip = Trip::create([
            'passenger_id' => $passenger->id, 'ride_id' => $ride->id, 'driver_id' => $driver->id,
            'origin' => 'Alamat pribadi', 'destination' => 'Lokasi pribadi', 'fare' => 5000,
            'status' => 'completed', 'trip_date' => today(), 'completed_at' => now(),
        ]);
        $trip->rating()->create(compact('score', 'comment'));
    }

    public function test_requires_passenger_and_ignores_seed_rating(): void
    {
        $driver = Driver::factory()->create(['rating' => 4.8, 'trip_count' => 34]);
        $url = "/api/v1/drivers/{$driver->id}/ratings";
        $this->getJson($url)->assertUnauthorized();
        Sanctum::actingAs(User::factory()->create(['role' => User::ROLE_ADMIN]));
        $this->getJson($url)->assertForbidden();
        Sanctum::actingAs(User::factory()->create(['role' => User::ROLE_PASSENGER]));
        $this->getJson('/api/v1/drivers/999999/ratings')->assertNotFound();
        $this->getJson($url.'?page=0')->assertUnprocessable();
        $this->getJson($url)->assertOk()->assertJsonPath('data.summary.average', null)
            ->assertJsonPath('data.summary.total', 0)->assertJsonCount(0, 'data.reviews');
    }

    public function test_public_fields_only_and_distribution_for_this_driver(): void
    {
        $driver = Driver::factory()->create(['rating' => 4.8, 'trip_count' => 34]);
        $user = User::factory()->create(['name' => 'Siti Nur Rahma', 'role' => User::ROLE_PASSENGER]);
        $this->review($driver, $user, 5, "Ramah. {$user->name} {$user->email}");
        $this->review($driver, User::factory()->create(['name' => 'Rusdi']), 2);
        $this->review(Driver::factory()->create(), $user, 1, 'Pengemudi lain');
        Sanctum::actingAs(User::factory()->create(['role' => User::ROLE_PASSENGER]));
        $date = now('Asia/Jakarta')->toDateString();
        $this->getJson("/api/v1/drivers/{$driver->id}/ratings")->assertOk()
            ->assertDontSee($user->email)->assertDontSee($user->name)
            ->assertExactJson(['data' => [
                'summary' => ['average' => 3.5, 'total' => 2, 'distribution' => [1 => 0, 2 => 1, 3 => 0, 4 => 0, 5 => 1]],
                'reviews' => [
                    ['reviewer_name' => 'R***', 'score' => 2, 'comment' => '', 'created_at' => $date],
                    ['reviewer_name' => 'Siti R.', 'score' => 5, 'comment' => 'Ramah. [nama] [email]', 'created_at' => $date],
                ],
                'meta' => ['current_page' => 1, 'last_page' => 1, 'per_page' => 10],
            ]]);
    }

    public function test_pages_are_newest_first_and_summary_covers_all_pages(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        Sanctum::actingAs($user);
        $driver = Driver::factory()->create();
        foreach (range(1, 11) as $i) {
            $this->review($driver, $user, 4, "Ulasan $i");
        }
        $url = "/api/v1/drivers/{$driver->id}/ratings";
        $this->getJson($url)->assertOk()->assertJsonCount(10, 'data.reviews')
            ->assertJsonPath('data.reviews.0.comment', 'Ulasan 11')->assertJsonPath('data.meta.last_page', 2);
        $this->getJson($url.'?page=2')->assertOk()->assertJsonCount(1, 'data.reviews')
            ->assertJsonPath('data.reviews.0.comment', 'Ulasan 1')->assertJsonPath('data.summary.distribution.4', 11);
    }
}
