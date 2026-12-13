<?php

namespace Tests\Feature\Api;

use App\Models\CostShare;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/** Modul 3 (Shiddiq). Kontrak: docs/api/kontrak-api.md bagian 4.1. */
class CostShareApiTest extends TestCase
{
    use RefreshDatabase;

    private function passenger(): User
    {
        return User::factory()->create();
    }

    private function tokenFor(User $user): string
    {
        return $user->createToken('test')->plainTextToken;
    }

    public function test_cost_shares_follow_the_api_contract_and_only_show_the_owners(): void
    {
        $owner = $this->passenger();
        $other = $this->passenger();
        CostShare::factory()->for($owner)->for(Ride::factory())->completed()->create([
            'fare_per_person' => 5000,
            'passenger_count' => 3,
        ]);
        CostShare::factory()->for($other)->for(Ride::factory())->create();

        $response = $this->withToken($this->tokenFor($owner))->getJson('/api/v1/cost-shares');

        $response->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonStructure(['data' => [[
                'id', 'booking_id', 'ride_id', 'driver_name', 'origin', 'destination',
                'trip_date', 'trip_status', 'fare_per_person', 'passenger_count',
                'payment_status', 'declared_at', 'confirmed_at',
            ]]])
            ->assertJsonPath('data.0.trip_status', 'completed')
            ->assertJsonPath('data.0.fare_per_person', 5000)
            ->assertJsonPath('data.0.passenger_count', 3)
            ->assertJsonPath('data.0.payment_status', 'unreported')
            ->assertJsonPath('data.0.booking_id', null);
    }

    public function test_cost_shares_require_login(): void
    {
        $this->getJson('/api/v1/cost-shares')
            ->assertStatus(401)
            ->assertExactJson(['message' => 'Sesi kamu berakhir. Silakan masuk lagi.']);
    }

    public function test_declare_payment_moves_a_finished_priced_trip_to_awaiting_confirmation(): void
    {
        $owner = $this->passenger();
        $share = CostShare::factory()->for($owner)->for(Ride::factory())->completed()->create([
            'fare_per_person' => 5000,
        ]);

        $this->withToken($this->tokenFor($owner))
            ->postJson("/api/v1/cost-shares/{$share->id}/declare-payment")
            ->assertOk()
            ->assertJsonPath('data.payment_status', 'awaiting_confirmation');

        $fresh = $share->fresh();
        $this->assertSame(CostShare::PAYMENT_AWAITING_CONFIRMATION, $fresh->payment_status);
        $this->assertNotNull($fresh->declared_at);
    }

    public function test_declare_payment_is_idempotent_once_awaiting_confirmation(): void
    {
        $owner = $this->passenger();
        $share = CostShare::factory()->for($owner)->for(Ride::factory())->awaitingConfirmation()->create();
        $declaredAt = $share->declared_at;

        $this->withToken($this->tokenFor($owner))
            ->postJson("/api/v1/cost-shares/{$share->id}/declare-payment")
            ->assertOk()
            ->assertJsonPath('data.payment_status', 'awaiting_confirmation');

        $this->assertTrue($declaredAt->equalTo($share->fresh()->declared_at));
    }

    public function test_declare_payment_rejects_unfinished_unset_and_confirmed_trips(): void
    {
        $owner = $this->passenger();
        $token = $this->tokenFor($owner);
        $scheduled = CostShare::factory()->for($owner)->for(Ride::factory())->create();
        $unset = CostShare::factory()->for($owner)->for(Ride::factory())->completed()->fareUnset()->create();
        $confirmed = CostShare::factory()->for($owner)->for(Ride::factory())->confirmed()->create();

        $this->withToken($token)->postJson("/api/v1/cost-shares/{$scheduled->id}/declare-payment")
            ->assertStatus(409)
            ->assertExactJson(['message' => 'Lapor bayar bisa setelah perjalanan selesai, ya.']);
        $this->withToken($token)->postJson("/api/v1/cost-shares/{$unset->id}/declare-payment")
            ->assertStatus(409)
            ->assertExactJson(['message' => 'Ongkos belum diatur penyedia, jadi belum bisa lapor bayar.']);
        $this->withToken($token)->postJson("/api/v1/cost-shares/{$confirmed->id}/declare-payment")
            ->assertStatus(409)
            ->assertExactJson(['message' => 'Pembayaran ini udah terkonfirmasi.']);
    }

    public function test_declare_payment_rejects_someone_elses_cost_share(): void
    {
        $owner = $this->passenger();
        $stranger = $this->passenger();
        $share = CostShare::factory()->for($owner)->for(Ride::factory())->completed()->create([
            'fare_per_person' => 5000,
        ]);

        $this->withToken($this->tokenFor($stranger))
            ->postJson("/api/v1/cost-shares/{$share->id}/declare-payment")
            ->assertStatus(403);

        $this->assertSame(CostShare::PAYMENT_UNREPORTED, $share->fresh()->payment_status);
    }

    public function test_declare_payment_on_missing_cost_share_is_404(): void
    {
        $this->withToken($this->tokenFor($this->passenger()))
            ->postJson('/api/v1/cost-shares/999/declare-payment')
            ->assertStatus(404)
            ->assertExactJson(['message' => 'Data tidak ditemukan.']);
    }
}
