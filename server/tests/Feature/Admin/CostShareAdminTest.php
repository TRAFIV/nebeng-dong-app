<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\CostShares\Pages\CreateCostShare;
use App\Filament\Resources\CostShares\Pages\ListCostShares;
use App\Models\CostShare;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

/** Admin membuat ongkos dan mengonfirmasi pembayaran (pemicu Modul 3). */
class CostShareAdminTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create(['role' => User::ROLE_ADMIN]);
    }

    public function test_only_admins_can_open_the_panel(): void
    {
        $this->actingAs($this->admin())->get('/admin/cost-shares')->assertOk();
        $this->actingAs(User::factory()->create())->get('/admin/cost-shares')->assertForbidden();
    }

    public function test_admin_creates_a_cost_share_autofilled_from_the_ride(): void
    {
        $this->actingAs($this->admin());
        $passenger = User::factory()->create();
        $ride = Ride::factory()->create([
            'origin_label' => 'Jl. Khatib Sulaiman',
            'destination_label' => 'Kampus Unand Limau Manis',
            'fare_per_person' => 5000,
        ]);

        Livewire::test(CreateCostShare::class)
            ->fillForm([
                'user_id' => $passenger->id,
                'ride_id' => $ride->id,
                'driver_name' => $ride->driver->name,
                'origin' => $ride->origin_label,
                'destination' => $ride->destination_label,
                'trip_date' => now()->toDateString(),
                'trip_status' => CostShare::TRIP_SCHEDULED,
                'fare_per_person' => $ride->fare_per_person,
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $share = CostShare::sole();
        $this->assertSame($passenger->id, $share->user_id);
        $this->assertSame('Jl. Khatib Sulaiman', $share->origin);
        $this->assertSame('Kampus Unand Limau Manis', $share->destination);
        $this->assertSame(CostShare::PAYMENT_UNREPORTED, $share->payment_status);
    }

    public function test_form_requires_passenger_route_and_trip_date(): void
    {
        $this->actingAs($this->admin());

        Livewire::test(CreateCostShare::class)
            ->fillForm([
                'user_id' => null,
                'ride_id' => null,
                'driver_name' => null,
                'origin' => null,
                'destination' => null,
                'trip_date' => null,
            ])
            ->call('create')
            ->assertHasFormErrors(['user_id', 'ride_id', 'driver_name', 'origin', 'destination', 'trip_date']);

        $this->assertSame(0, CostShare::count());
    }

    public function test_confirm_payment_action_only_appears_once_awaiting_confirmation(): void
    {
        $this->actingAs($this->admin());
        $unreported = CostShare::factory()->for(Ride::factory())->create();
        $awaiting = CostShare::factory()->for(Ride::factory())->awaitingConfirmation()->create();

        Livewire::test(ListCostShares::class)
            ->assertTableActionHidden('confirmPayment', $unreported)
            ->assertTableActionVisible('confirmPayment', $awaiting);
    }

    public function test_confirm_payment_action_sets_confirmed_and_timestamp(): void
    {
        $this->actingAs($this->admin());
        $awaiting = CostShare::factory()->for(Ride::factory())->awaitingConfirmation()->create();

        Livewire::test(ListCostShares::class)
            ->callTableAction('confirmPayment', $awaiting);

        $fresh = $awaiting->fresh();
        $this->assertSame(CostShare::PAYMENT_CONFIRMED, $fresh->payment_status);
        $this->assertNotNull($fresh->confirmed_at);
    }
}
