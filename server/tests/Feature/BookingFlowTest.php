<?php

namespace Tests\Feature;

use App\Filament\Resources\Bookings\BookingResource;
use App\Filament\Resources\Bookings\Pages\ListBookings;
use App\Filament\Resources\CostShares\Pages\EditCostShare;
use App\Filament\Resources\CostShares\Pages\ListCostShares;
use App\Models\Booking;
use App\Models\CostShare;
use App\Models\Device;
use App\Models\Ride;
use App\Models\Trip;
use App\Models\User;
use App\Services\Push\PushSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;
use Tests\Support\FakePushSender;
use Tests\TestCase;

/** Alur antarmodul: pesan → terima → selesai → bayar → nilai (keputusan 15). */
class BookingFlowTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create(['role' => User::ROLE_ADMIN]);
    }

    private function dailyRide(array $state = []): Ride
    {
        return Ride::factory()->create(['schedule_days' => [1, 2, 3, 4, 5, 6, 7], ...$state]);
    }

    public function test_one_booking_runs_from_request_to_rating(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $admin = $this->admin();
        $passenger = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        Device::create(['user_id' => $passenger->id, 'token' => 'hp-mikail']);
        $ride = $this->dailyRide(['fare_per_person' => 5000]);

        // Penumpang memesan dari aplikasi.
        Sanctum::actingAs($passenger);
        $id = $this->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => today()->toDateString(),
            'pickup_location' => 'Halte Ulak Karang',
        ])->assertCreated()->json('data.id');

        // Admin menerima: perjalanan dan ongkos langsung ada.
        $this->actingAs($admin);
        Livewire::test(ListBookings::class)
            ->callTableAction('accept', $id)
            ->assertDispatched('refresh-sidebar');
        $share = CostShare::sole();
        $trip = Trip::sole();
        $this->assertSame([$id, 5000, 1], [$share->booking_id, $share->fare_per_person, $share->passenger_count]);
        $this->assertSame('scheduled', $trip->status);

        // Admin menandai selesai satu kali: pesanan, ongkos, perjalanan ikut selesai.
        Livewire::test(ListCostShares::class)->callTableAction('markCompleted', $share);

        Sanctum::actingAs($passenger);
        $this->getJson("/api/v1/bookings/{$id}")
            ->assertJsonPath('data.trip_status', 'completed')
            ->assertJsonPath('data.cost_share_id', $share->id)
            ->assertJsonPath('data.trip_id', $trip->id);
        $this->postJson("/api/v1/cost-shares/{$share->id}/declare-payment")->assertOk();

        $this->actingAs($admin);
        Livewire::test(ListCostShares::class)->callTableAction('confirmPayment', $share->fresh());

        Sanctum::actingAs($passenger);
        $this->postJson("/api/v1/trips/{$trip->id}/rating", ['score' => 5])->assertOk();
        $this->getJson('/api/v1/me/summary')
            ->assertJsonPath('data.completed_trips', 1)
            ->assertJsonPath('data.confirmed_paid', 5000);

        $this->assertSame(1, CostShare::count());
        $this->assertSame(1, Trip::count());
        $this->assertSame(
            ['booking', 'cost_share', 'cost_share'],
            array_map(fn (array $sent) => $sent['data']['type'], $push->sent),
        );
    }

    public function test_cancelling_an_accepted_booking_removes_its_trip_and_cost_then_can_rebook(): void
    {
        $passenger = User::factory()->create();
        $ride = $this->dailyRide(['seat_capacity' => 2]);
        $other = Booking::factory()->for($ride)->create(['trip_date' => today()]);
        $other->accept();
        $booking = Booking::factory()->for($passenger)->for($ride)->create(['trip_date' => today()]);
        $booking->accept();
        $this->assertSame([2, 2], CostShare::pluck('passenger_count')->all());

        Sanctum::actingAs($passenger);
        $this->postJson("/api/v1/bookings/{$booking->id}/cancel")
            ->assertOk()
            ->assertJsonPath('data.cost_share_id', null)
            ->assertJsonPath('data.trip_id', null);

        // Yang tersisa hanya milik penumpang lain, dan rombongannya berkurang.
        $this->assertSame($other->fresh()->cost_share_id, CostShare::sole()->id);
        $this->assertSame(1, CostShare::sole()->passenger_count);
        $this->assertSame($other->fresh()->trip_id, Trip::sole()->id);

        $again = Booking::factory()->for($passenger)->for($ride)->create(['trip_date' => today()]);
        $again->accept();
        $this->assertSame(2, Trip::count());
        $this->assertNotNull($again->cost_share_id);
    }

    public function test_cancelling_a_waiting_booking_leaves_manual_cost_records_alone(): void
    {
        $booking = Booking::factory()->for($this->dailyRide())->create(['trip_date' => today()]);
        $manual = CostShare::factory()->create([
            'user_id' => $booking->user_id, 'ride_id' => $booking->ride_id, 'trip_date' => today(),
        ]);

        $booking->cancel();

        $this->assertModelExists($manual);
    }

    public function test_accept_reuses_cost_the_admin_already_noted_and_unset_fare_stays_unset(): void
    {
        $booking = Booking::factory()->for($this->dailyRide())->create(['trip_date' => today(), 'fare_per_person' => 0]);
        $manual = CostShare::factory()->create([
            'user_id' => $booking->user_id, 'ride_id' => $booking->ride_id,
            'trip_date' => today(), 'fare_per_person' => 7000,
        ]);
        $booking->accept();
        $this->assertSame($manual->id, CostShare::sole()->id);
        $this->assertSame(7000, $manual->fresh()->fare_per_person);

        $unset = Booking::factory()->for($this->dailyRide())->create(['trip_date' => today(), 'fare_per_person' => 0]);
        $unset->accept();
        $this->assertNull(CostShare::findOrFail($unset->cost_share_id)->fare_per_person);
    }

    public function test_admin_sees_waiting_bookings_first_and_cost_from_booking_is_locked(): void
    {
        $this->actingAs($this->admin());
        $waiting = Booking::factory()->for($this->dailyRide())->create(['trip_date' => today()]);
        $accepted = Booking::factory()->for($this->dailyRide())->create(['trip_date' => today()]);
        $accepted->accept();

        $this->assertSame('1', BookingResource::getNavigationBadge());
        Livewire::test(ListBookings::class, ['activeTab' => 'menunggu'])
            ->assertCanSeeTableRecords([$waiting])
            ->assertCanNotSeeTableRecords([$accepted])
            ->mountTableAction('view', $waiting)
            ->assertSee($waiting->pickup_location);
        Livewire::test(ListBookings::class, ['activeTab' => 'diterima'])
            ->assertCanSeeTableRecords([$accepted])
            ->assertCanNotSeeTableRecords([$waiting]);

        Livewire::test(EditCostShare::class, ['record' => $accepted->cost_share_id])
            ->assertFormFieldIsDisabled('trip_date')
            ->assertActionHidden('delete')
            ->fillForm(['fare_per_person' => 6000])
            ->call('save')
            ->assertHasNoFormErrors();
        $share = CostShare::findOrFail($accepted->cost_share_id);
        $this->assertSame(6000, $share->fare_per_person);
        $this->assertSame($accepted->id, $share->booking_id);
    }
}
