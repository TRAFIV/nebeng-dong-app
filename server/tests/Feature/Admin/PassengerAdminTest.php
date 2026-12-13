<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Passengers\Pages\ListPassengers;
use App\Models\Booking;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

/** Admin melihat akun penumpang dan mengganti kata sandi yang lupa (FR-17). */
class PassengerAdminTest extends TestCase
{
    use RefreshDatabase;

    public function test_list_shows_passengers_but_never_admins(): void
    {
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        $passenger = User::factory()->create(['name' => 'Siti Rahma']);
        Booking::factory()->for($passenger)->count(2)->create();

        $this->actingAs($passenger)->get('/admin/passengers')->assertForbidden();
        $this->actingAs($admin)->get('/admin/passengers')->assertOk()->assertSee('Siti Rahma');
        Livewire::test(ListPassengers::class)
            ->assertCanSeeTableRecords([$passenger])
            ->assertCanNotSeeTableRecords([$admin])
            ->assertTableColumnStateSet('bookings_count', 2, $passenger)
            ->assertTableColumnStateSet('finished_count', 0, $passenger);
    }

    public function test_reset_password_signs_the_passenger_out_everywhere(): void
    {
        $this->actingAs(User::factory()->create(['role' => User::ROLE_ADMIN]));
        $passenger = User::factory()->create(['email' => 'siti@student.unand.ac.id', 'password' => 'lama12345']);
        $passenger->createToken('mobile');

        Livewire::test(ListPassengers::class)
            ->callTableAction('resetPassword', $passenger, ['password' => 'pendek'])
            ->assertHasTableActionErrors(['password']);
        $this->assertSame(1, $passenger->tokens()->count());

        Livewire::test(ListPassengers::class)
            ->callTableAction('resetPassword', $passenger, ['password' => 'baru12345'])
            ->assertHasNoTableActionErrors();
        $this->assertSame(0, $passenger->tokens()->count());

        $login = fn (string $password) => $this->postJson('/api/v1/auth/login', ['email' => 'siti@student.unand.ac.id', 'password' => $password]);
        $login('lama12345')->assertUnprocessable();
        $login('baru12345')->assertOk();
    }
}
