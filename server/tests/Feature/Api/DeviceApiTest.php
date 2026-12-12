<?php

namespace Tests\Feature\Api;

use App\Models\Device;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/** Pendaftaran HP untuk notifikasi (POST/DELETE /devices). */
class DeviceApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_register_and_unregister_a_phone(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/devices', ['fcm_token' => 'token-hp-1'])->assertNoContent();
        $this->postJson('/api/v1/devices', ['fcm_token' => 'token-hp-1'])->assertNoContent();
        $this->assertSame(1, $user->devices()->count());

        $this->deleteJson('/api/v1/devices', ['fcm_token' => 'token-hp-1'])->assertNoContent();
        $this->assertSame(0, Device::count());
    }

    public function test_token_follows_the_last_account_on_that_phone(): void
    {
        $first = User::factory()->create();
        $second = User::factory()->create();

        Sanctum::actingAs($first);
        $this->postJson('/api/v1/devices', ['fcm_token' => 'hp-bersama'])->assertNoContent();
        Sanctum::actingAs($second);
        $this->postJson('/api/v1/devices', ['fcm_token' => 'hp-bersama'])->assertNoContent();

        $this->assertSame($second->id, Device::sole()->user_id);
        // Akun lain tidak bisa melepas token milik akun ini.
        Sanctum::actingAs($first);
        $this->deleteJson('/api/v1/devices', ['fcm_token' => 'hp-bersama'])->assertNoContent();
        $this->assertSame(1, Device::count());
    }

    public function test_requires_login_and_a_token(): void
    {
        $this->postJson('/api/v1/devices', ['fcm_token' => 'x'])->assertUnauthorized();

        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/devices', [])
            ->assertUnprocessable()
            ->assertJsonPath('errors.fcm_token.0', 'Token notifikasi wajib dikirim.');
    }
}
