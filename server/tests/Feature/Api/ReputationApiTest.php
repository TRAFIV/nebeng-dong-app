<?php

namespace Tests\Feature\Api;

use App\Filament\Resources\Trips\Pages\ListTrips;
use App\Models\Ride;
use App\Models\Trip;
use App\Models\User;
use App\Services\CompleteTrip;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Tests\TestCase;

class ReputationApiTest extends TestCase
{
    use RefreshDatabase;

    private function trip(User $user, string $status = 'completed'): Trip
    {
        $ride = Ride::factory()->create();

        return Trip::create([
            'passenger_id' => $user->id, 'ride_id' => $ride->id,
            'driver_id' => $ride->driver_id, 'trip_date' => today(),
            'origin' => $ride->origin_label, 'destination' => $ride->destination_label,
            'fare' => 5000, 'status' => $status,
            'completed_at' => $status === 'completed' ? now() : null,
        ]);
    }

    public function test_authentication_and_ownership_are_enforced(): void
    {
        $this->getJson('/api/v1/trips')->assertUnauthorized();
        $this->getJson('/api/v1/me/summary')->assertUnauthorized();
        $this->postJson('/api/v1/devices', ['fcm_token' => 'test'])->assertUnauthorized();
        $owner = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $other = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $own = $this->trip($owner);
        $foreign = $this->trip($other);
        Sanctum::actingAs($owner);
        $this->getJson('/api/v1/trips?status=completed')->assertOk()
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $own->id);
        $this->postJson("/api/v1/trips/{$foreign->id}/rating", ['score' => 5])->assertNotFound();
        $this->assertDatabaseCount('trip_ratings', 0);
    }

    public function test_rating_validation_duplicate_and_summary(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $trip = $this->trip($user);
        $pending = $this->trip($user, 'scheduled');
        $this->trip(User::factory()->create(['role' => User::ROLE_PASSENGER]));
        Sanctum::actingAs($user);
        $url = "/api/v1/trips/{$trip->id}/rating";
        foreach ([0, 6, 1.5] as $score) {
            $this->postJson($url, ['score' => $score])->assertUnprocessable();
        }
        $this->postJson($url, ['score' => 5, 'comment' => str_repeat('a', 201)])->assertUnprocessable();
        $this->postJson("/api/v1/trips/{$pending->id}/rating", ['score' => 5])->assertConflict();
        $this->postJson($url, ['score' => 4, 'comment' => '  Ramah  ', 'passenger_id' => 999])
            ->assertOk()->assertJsonPath('data.rating.score', 4)->assertJsonPath('data.rating.comment', 'Ramah');
        $this->postJson($url, ['score' => 5])->assertConflict();
        $this->assertDatabaseCount('trip_ratings', 1);
        $this->getJson('/api/v1/me/summary')->assertOk()->assertExactJson(['data' => [
            'completed_trips' => 1, 'rated_trips' => 1, 'total_trip_fare' => 5000,
            'confirmed_paid' => null, 'cost_summary_available' => false,
        ]]);
    }

    public function test_admin_completes_trip_then_passenger_can_rate(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $trip = $this->trip($user, 'scheduled');
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        app(CompleteTrip::class)->handle($admin, $trip);
        app(CompleteTrip::class)->handle($admin, $trip);
        $this->assertSame('completed', $trip->fresh()->status);
        Sanctum::actingAs($user);
        $this->postJson("/api/v1/trips/{$trip->id}/rating", ['score' => 5])->assertOk();
    }

    public function test_admin_panel_completion_action_and_passenger_boundary(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $trip = $this->trip($user, 'scheduled');
        $this->actingAs(User::factory()->create(['role' => User::ROLE_ADMIN]));
        $this->get('/admin/trips')->assertOk();
        Livewire::test(ListTrips::class)->callTableAction('complete', $trip);
        $this->assertSame('completed', $trip->fresh()->status);
        $this->actingAs($user)->get('/admin/trips')->assertForbidden();
    }

    public function test_passenger_cannot_complete_a_trip(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $trip = $this->trip($user, 'scheduled');
        try {
            app(CompleteTrip::class)->handle($user, $trip);
            $this->fail('Passenger must not complete a trip.');
        } catch (HttpException $error) {
            $this->assertSame(403, $error->getStatusCode());
        }
        $this->assertSame('scheduled', $trip->fresh()->status);
    }

    public function test_future_trip_cannot_be_completed(): void
    {
        $trip = $this->trip(User::factory()->create(['role' => User::ROLE_PASSENGER]), 'scheduled');
        $trip->update(['trip_date' => today()->addDay()]);
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        try {
            app(CompleteTrip::class)->handle($admin, $trip);
            $this->fail('Future trip must stay scheduled.');
        } catch (HttpException $error) {
            $this->assertSame(422, $error->getStatusCode());
        }
        $this->assertSame('scheduled', $trip->fresh()->status);
    }

    public function test_device_registration_is_validated_and_idempotent(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $session = $user->createToken('mobile');
        $this->withToken($session->plainTextToken);
        $this->postJson('/api/v1/devices', ['fcm_token' => ' '])->assertUnprocessable();
        $this->postJson('/api/v1/devices', ['fcm_token' => 'test-token'])->assertNoContent();
        $this->postJson('/api/v1/devices', ['fcm_token' => 'test-token'])->assertNoContent();
        $this->assertDatabaseCount('passenger_devices', 1);
        $this->assertDatabaseHas('passenger_devices', ['user_id' => $user->id, 'token_hash' => hash('sha256', 'test-token')]);
        $this->postJson('/api/v1/auth/logout')->assertNoContent();
        $this->assertDatabaseCount('passenger_devices', 0);
        Sanctum::actingAs(User::factory()->create(['role' => User::ROLE_ADMIN]));
        $this->getJson('/api/v1/trips')->assertForbidden();
        $this->getJson('/api/v1/me/summary')->assertForbidden();
        $this->postJson('/api/v1/devices', ['fcm_token' => 'other'])->assertForbidden();
    }
}
