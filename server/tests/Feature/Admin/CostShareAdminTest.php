<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\CostShares\CostShareResource;
use App\Filament\Resources\CostShares\Pages\CreateCostShare;
use App\Filament\Resources\CostShares\Pages\EditCostShare;
use App\Filament\Resources\CostShares\Pages\ListCostShares;
use App\Models\CostShare;
use App\Models\Device;
use App\Models\Ride;
use App\Models\Trip;
use App\Models\User;
use App\Services\CompleteCostShareTrip;
use App\Services\Push\PushSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Tests\Support\FakePushSender;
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

    public function test_confirming_and_finishing_notify_the_passengers_phone(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $this->actingAs($this->admin());
        $scheduled = CostShare::factory()->for(Ride::factory())->create(['trip_date' => today()]);
        $awaiting = CostShare::factory()->for(Ride::factory())->awaitingConfirmation()->create();
        Device::create(['user_id' => $scheduled->user_id, 'token' => 'hp-a']);
        Device::create(['user_id' => $awaiting->user_id, 'token' => 'hp-b']);

        Livewire::test(ListCostShares::class)
            ->assertTableActionVisible('markCompleted', $scheduled)
            ->assertTableActionHidden('markCompleted', $awaiting)
            ->callTableAction('markCompleted', $scheduled)
            ->callTableAction('confirmPayment', $awaiting);

        $this->assertSame(CostShare::TRIP_COMPLETED, $scheduled->fresh()->trip_status);
        $this->assertSame(['hp-a', 'hp-b'], array_column($push->sent, 'token'));
        $this->assertSame(['type' => 'cost_share', 'id' => (string) $scheduled->id], $push->sent[0]['data']);
        $this->assertSame('Pembayaran lunas ✅', $push->sent[1]['title']);
    }

    public function test_tabs_and_menu_badge_point_to_payments_waiting_for_the_admin(): void
    {
        $this->actingAs($this->admin());
        $awaiting = CostShare::factory()->for(Ride::factory())->awaitingConfirmation()->create();
        $paid = CostShare::factory()->for(Ride::factory())->confirmed()->create();

        Livewire::test(ListCostShares::class, ['activeTab' => 'menunggu'])
            ->assertCanSeeTableRecords([$awaiting])
            ->assertCanNotSeeTableRecords([$paid]);
        Livewire::test(ListCostShares::class, ['activeTab' => 'lunas'])
            ->assertCanSeeTableRecords([$paid])
            ->assertCanNotSeeTableRecords([$awaiting]);
        $this->assertSame('1', CostShareResource::getNavigationBadge());
    }

    public function test_one_finish_button_completes_cost_and_trip_so_passenger_can_rate(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $this->actingAs($this->admin());
        $share = CostShare::factory()->for(Ride::factory())->create(['trip_date' => today(), 'fare_per_person' => 5000]);
        Device::create(['user_id' => $share->user_id, 'token' => 'hp-a']);

        Livewire::test(ListCostShares::class)->callTableAction('markCompleted', $share);
        // Ditekan lagi (mis. dua tab admin) tidak membuat perjalanan atau notifikasi ganda.
        app(CompleteCostShareTrip::class)->handle(auth()->user(), $share->fresh());

        $trip = Trip::sole();
        $this->assertSame(CostShare::TRIP_COMPLETED, $share->fresh()->trip_status);
        $this->assertSame('completed', $trip->status);
        $this->assertSame([$share->user_id, $share->ride_id, 5000], [$trip->passenger_id, $trip->ride_id, $trip->fare]);
        $this->assertCount(1, $push->sent);
        $this->assertSame('cost_share', $push->sent[0]['data']['type']);

        Sanctum::actingAs($share->user);
        $this->postJson("/api/v1/trips/{$trip->id}/rating", ['score' => 5])->assertOk();
    }

    public function test_future_trip_cannot_be_finished_yet(): void
    {
        $this->actingAs($this->admin());
        $future = CostShare::factory()->for(Ride::factory())->create(['trip_date' => today()->addDay()]);

        Livewire::test(ListCostShares::class)->assertTableActionDisabled('markCompleted', $future);
        // Dipaksa lewat jalan lain pun tetap ditolak server.
        try {
            app(CompleteCostShareTrip::class)->handle(auth()->user(), $future);
            $this->fail('Perjalanan yang belum tiba harus ditolak.');
        } catch (HttpException $error) {
            $this->assertSame('Tanggal perjalanan belum tiba.', $error->getMessage());
        }

        $this->assertSame(CostShare::TRIP_SCHEDULED, $future->fresh()->trip_status);
        $this->assertSame(0, Trip::count());
    }

    public function test_setting_the_fare_for_the_first_time_notifies_the_passenger(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $this->actingAs($this->admin());
        $share = CostShare::factory()->for(Ride::factory())->fareUnset()->create(['driver_name' => 'Rizki']);
        Device::create(['user_id' => $share->user_id, 'token' => 'hp-a']);

        Livewire::test(EditCostShare::class, ['record' => $share->id])
            ->fillForm(['fare_per_person' => 5000])
            ->call('save')->assertHasNoFormErrors();

        $this->assertCount(1, $push->sent);
        $this->assertSame('Ongkosmu sudah diatur', $push->sent[0]['title']);
        $this->assertSame('Ongkos ke Rizki jadi Rp5.000.', $push->sent[0]['body']);
        $this->assertSame(['type' => 'cost_share', 'id' => (string) $share->id], $push->sent[0]['data']);
    }

    public function test_changing_an_already_set_fare_notifies_with_a_different_title(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $this->actingAs($this->admin());
        $share = CostShare::factory()->for(Ride::factory())->create(['driver_name' => 'Rizki', 'fare_per_person' => 5000]);
        Device::create(['user_id' => $share->user_id, 'token' => 'hp-a']);

        Livewire::test(EditCostShare::class, ['record' => $share->id])
            ->fillForm(['fare_per_person' => 7000])
            ->call('save')->assertHasNoFormErrors();

        $this->assertCount(1, $push->sent);
        $this->assertSame('Ongkosmu berubah', $push->sent[0]['title']);
        $this->assertSame('Ongkos ke Rizki jadi Rp7.000.', $push->sent[0]['body']);
    }

    public function test_saving_without_changing_the_fare_sends_nothing(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $this->actingAs($this->admin());
        $share = CostShare::factory()->for(Ride::factory())->create(['fare_per_person' => 5000]);
        Device::create(['user_id' => $share->user_id, 'token' => 'hp-a']);

        Livewire::test(EditCostShare::class, ['record' => $share->id])
            ->fillForm(['destination' => 'Kampus Unand Limau Manis'])
            ->call('save')->assertHasNoFormErrors();

        $this->assertCount(0, $push->sent);
    }

    public function test_clearing_the_fare_sends_nothing(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $this->actingAs($this->admin());
        $share = CostShare::factory()->for(Ride::factory())->create(['fare_per_person' => 5000]);
        Device::create(['user_id' => $share->user_id, 'token' => 'hp-a']);

        Livewire::test(EditCostShare::class, ['record' => $share->id])
            ->fillForm(['fare_per_person' => null])
            ->call('save')->assertHasNoFormErrors();

        $this->assertNull($share->fresh()->fare_per_person);
        $this->assertCount(0, $push->sent);
    }
}
