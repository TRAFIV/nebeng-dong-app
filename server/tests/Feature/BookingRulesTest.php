<?php

namespace Tests\Feature;

use App\Filament\Resources\Bookings\Pages\ListBookings;
use App\Filament\Resources\CostShares\Pages\EditCostShare;
use App\Filament\Resources\CostShares\Pages\ListCostShares;
use App\Models\Booking;
use App\Models\CostShare;
use App\Models\Device;
use App\Models\Driver;
use App\Models\Ride;
use App\Models\Trip;
use App\Models\User;
use App\Services\CompleteCostShareTrip;
use App\Services\Push\PushSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Livewire\Livewire;
use Tests\Support\FakePushSender;
use Tests\TestCase;

/** Kapan sebuah aksi boleh dilakukan; jam tes Selasa 15 Desember 2026. */
class BookingRulesTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create(['role' => User::ROLE_ADMIN]);
    }

    private function passenger(): User
    {
        return User::factory()->create(['role' => User::ROLE_PASSENGER]);
    }

    private function ride(array $state = []): Ride
    {
        return Ride::factory()->create([
            'schedule_days' => [1, 2, 3, 4, 5, 6, 7],
            'departure_time' => '07.30',
            ...$state,
        ]);
    }

    private function at(string $time): void
    {
        $this->travelTo(Carbon::parse("2026-12-15 {$time}", 'Asia/Jakarta'));
    }

    public function test_today_follows_indonesian_time_just_after_midnight(): void
    {
        // 00.30 WIB masih tanggal 14 di UTC; penumpang melihat tanggal 15.
        $this->at('00:30');
        $ride = $this->ride();
        Sanctum::actingAs($this->passenger());

        $this->assertSame('2026-12-15', today()->toDateString());
        $this->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id, 'trip_date' => '2026-12-14', 'pickup_location' => 'Halte',
        ])->assertUnprocessable();
        $this->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id, 'trip_date' => '2026-12-15', 'pickup_location' => 'Halte',
        ])->assertCreated();
    }

    public function test_a_ride_that_already_left_today_is_not_offered_or_bookable(): void
    {
        $this->at('07:31');
        $ride = $this->ride();
        Sanctum::actingAs($this->passenger());

        $this->getJson('/api/v1/rides?date=2026-12-15')->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/rides?date=2026-12-16')->assertJsonCount(1, 'data');
        $this->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id, 'trip_date' => '2026-12-15', 'pickup_location' => 'Halte',
        ])->assertUnprocessable()->assertJsonPath('errors.trip_date.0', 'Tebengan ini sudah berangkat hari ini. Pilih tanggal lain, ya.');
        $this->assertSame('2026-12-16', $ride->nextRunDate()->toDateString());
    }

    public function test_pickup_must_be_on_the_drivers_route(): void
    {
        $ride = $this->ride();
        Sanctum::actingAs($this->passenger());
        $book = fn (float $lat, float $lng) => $this->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id, 'trip_date' => '2026-12-16', 'pickup_location' => 'Halte',
            'pickup_lat' => $lat, 'pickup_lng' => $lng,
        ]);

        // Paris, lalu ± 80 m di utara titik awal jalur.
        foreach ([[48.8566, 2.3522], [-0.9092049, 100.3548088]] as [$lat, $lng]) {
            $book($lat, $lng)->assertUnprocessable()
                ->assertJsonPath('errors.pickup_location.0', 'Titik jemput harus di jalan yang dilewati tebengan. Pilih lagi di peta, ya.');
        }
        $this->assertSame(0, Booking::count());
        // Di jalurnya, dengan beda pembulatan ± 10 m.
        $book(-0.9098349, 100.3548088)->assertCreated();
    }

    public function test_booking_detail_carries_the_route_for_the_trip_estimate(): void
    {
        $passenger = $this->passenger();
        $booking = Booking::factory()->for($passenger)->for($this->ride())->create(['trip_date' => today()]);
        Sanctum::actingAs($passenger);

        // Tetap ada setelah tebengan berangkat, saat /rides sudah tidak memuatnya.
        $this->at('07:40');
        $this->getJson("/api/v1/bookings/{$booking->id}")
            ->assertOk()
            ->assertJsonPath('data.route.duration_s', 1168)
            ->assertJsonPath('data.route.coordinates.0', [100.3548088, -0.9099249]);
        // Daftar tidak memuat jalur supaya tetap ringan.
        $this->assertArrayNotHasKey('route', $this->getJson('/api/v1/bookings')->json('data.0'));
    }

    public function test_accept_button_is_off_when_seats_are_gone_or_the_ride_left(): void
    {
        $this->actingAs($this->admin());
        $ride = $this->ride(['seat_capacity' => 1]);
        $first = Booking::factory()->for($ride)->create(['trip_date' => today()]);
        $second = Booking::factory()->for($ride)->create(['trip_date' => today()]);
        Livewire::test(ListBookings::class)->assertTableActionEnabled('accept', $second);

        $first->accept();
        Livewire::test(ListBookings::class)
            ->assertTableActionDisabled('accept', $second)
            ->assertTableActionEnabled('reject', $second);

        $tomorrow = Booking::factory()->for($ride)->create(['trip_date' => today()->addDay()]);
        $this->at('07:31');
        Livewire::test(ListBookings::class)->assertTableActionEnabled('accept', $tomorrow);
        $this->travelTo(Carbon::parse('2026-12-16 07:31', 'Asia/Jakarta'));
        Livewire::test(ListBookings::class)->assertTableActionDisabled('accept', $tomorrow);
    }

    public function test_passenger_cannot_cancel_after_departure_but_admin_can(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $passenger = $this->passenger();
        Device::create(['user_id' => $passenger->id, 'token' => 'hp']);
        $booking = Booking::factory()->for($passenger)->for($this->ride())->create(['trip_date' => today()]);
        $booking->accept();

        $this->at('07:31');
        Sanctum::actingAs($passenger);
        $this->postJson("/api/v1/bookings/{$booking->id}/cancel")
            ->assertConflict()
            ->assertJsonPath('message', 'Tebengannya sudah berangkat, jadi tidak bisa dibatalkan lagi.');
        $this->assertSame(1, CostShare::count());

        $this->actingAs($this->admin());
        Livewire::test(ListBookings::class)->callTableAction('cancelAccepted', $booking);
        $this->assertSame(Booking::STATUS_CANCELLED, $booking->fresh()->status);
        $this->assertSame([0, 0], [CostShare::count(), Trip::count()]);
        $this->assertSame('Tebenganmu dibatalkan', $push->sent[0]['title']);
    }

    public function test_rating_updates_the_driver_once_and_is_reported_on_the_booking(): void
    {
        $driver = Driver::factory()->create(['rating' => 0, 'trip_count' => 0]);
        $ride = $this->ride(['driver_id' => $driver->id]);
        $bookings = collect([5, 2])->map(function (int $score) use ($ride) {
            $booking = Booking::factory()->for($this->passenger())->for($ride)->create(['trip_date' => today()]);
            $booking->accept();

            return [$booking->fresh(), $score];
        });
        $admin = $this->admin();
        foreach ($bookings as [$booking, $score]) {
            app(CompleteCostShareTrip::class)->handle($admin, CostShare::findOrFail($booking->cost_share_id));
        }
        // Dua penumpang, satu perjalanan pengemudi.
        $this->assertSame(1, $driver->fresh()->trip_count);

        foreach ($bookings as [$booking, $score]) {
            Sanctum::actingAs($booking->user);
            $this->getJson("/api/v1/bookings/{$booking->id}")->assertJsonPath('data.rating_score', null);
            $this->postJson("/api/v1/trips/{$booking->trip_id}/rating", ['score' => $score])->assertOk();
            $this->postJson("/api/v1/trips/{$booking->trip_id}/rating", ['score' => 1])->assertConflict();
            $this->getJson('/api/v1/bookings')->assertJsonPath('data.0.rating_score', $score);
        }
        $this->assertSame(3.5, $driver->fresh()->rating);
        $this->getJson('/api/v1/rides?date=2026-12-16')->assertJsonPath('data.0.driver.rating', 3.5);
    }

    public function test_demo_rating_is_kept_as_the_starting_average(): void
    {
        $driver = Driver::factory()->create(['rating' => 4.8, 'trip_count' => 2]);
        $driver->addRating(1);
        // (4,8 × 2 + 1) / 3 = 3,53
        $this->assertSame([3.5, 3], [$driver->rating, $driver->rating_count]);
    }

    public function test_wrong_payment_report_can_be_returned_and_paid_fare_is_locked(): void
    {
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);
        $this->actingAs($this->admin());
        $share = CostShare::factory()->for(Ride::factory())->awaitingConfirmation()->create();
        Device::create(['user_id' => $share->user_id, 'token' => 'hp']);

        Livewire::test(EditCostShare::class, ['record' => $share->id])->assertFormFieldIsDisabled('fare_per_person');
        Livewire::test(ListCostShares::class)->callTableAction('rejectPayment', $share);
        $this->assertSame([CostShare::PAYMENT_UNREPORTED, null], [$share->fresh()->payment_status, $share->fresh()->declared_at]);
        $this->assertSame('Pembayaranmu belum diterima', $push->sent[0]['title']);
        Livewire::test(EditCostShare::class, ['record' => $share->id])->assertFormFieldIsEnabled('fare_per_person');

        Sanctum::actingAs($share->user);
        $this->postJson("/api/v1/cost-shares/{$share->id}/declare-payment")->assertOk();
    }

    public function test_fare_set_after_the_trip_reaches_the_passengers_recap(): void
    {
        $passenger = $this->passenger();
        $booking = Booking::factory()->for($passenger)->for($this->ride())->create(['trip_date' => today(), 'fare_per_person' => 0]);
        $booking->accept();
        $share = CostShare::findOrFail($booking->fresh()->cost_share_id);
        app(CompleteCostShareTrip::class)->handle($this->admin(), $share);
        $share->refresh()->update(['fare_per_person' => 8000]);

        Sanctum::actingAs($passenger);
        $this->getJson('/api/v1/me/summary')->assertJsonPath('data.total_trip_fare', 8000);
    }

    public function test_one_off_ride_can_only_be_booked_for_its_date(): void
    {
        $ride = Ride::factory()->once('2026-12-17')->create(['seat_capacity' => 1]);
        Sanctum::actingAs($this->passenger());
        $book = fn (string $date) => $this->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id, 'trip_date' => $date, 'pickup_location' => 'Halte',
        ]);

        $book('2026-12-16')->assertUnprocessable()
            ->assertJsonPath('errors.trip_date.0', 'Tebengan ini tidak beroperasi pada hari tersebut.');
        $book('2026-12-17')->assertCreated();
        Booking::sole()->accept();
        $this->assertSame(0, $ride->seatsLeftOn($ride->nextRunDate()));
        $this->getJson('/api/v1/rides?date=2026-12-17')->assertJsonCount(0, 'data');
    }
}
