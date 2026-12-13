<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Device;
use App\Models\Ride;
use App\Models\User;
use App\Services\Push\PushSender;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Support\FakePushSender;
use Tests\TestCase;

/** Pengingat berangkat 30 menit sebelum cabut untuk pesanan diterima (Modul 2). */
class RemindBookingsCommandTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    public function test_reminds_accepted_scheduled_booking_within_30_minutes_once(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-14 07:05:00', 'Asia/Jakarta'));
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);

        $user = User::factory()->create();
        Device::create(['user_id' => $user->id, 'token' => 'hp-penumpang-1', 'platform' => 'android']);
        $ride = Ride::factory()->create();

        $dueSoon = Booking::factory()->for($ride)->for($user)->accepted()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.30',
            'driver_name' => 'Mikail Samyth',
            'pickup_location' => 'Halte Trans Padang Ulak Karang',
        ]);

        // Tepat 30 menit ke depan (07.35) juga termasuk jendela pengingat.
        $atBoundary = Booking::factory()->for($ride)->for($user)->accepted()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.35',
            'driver_name' => 'Taris Rafivdean',
            'pickup_location' => 'Simpang Alai',
        ]);

        $this->artisan('bookings:remind')->assertExitCode(0);

        $this->assertCount(2, $push->sent);
        $this->assertSame('hp-penumpang-1', $push->sent[0]['token']);
        $this->assertSame('Tebenganmu cabut 25 menit lagi', $push->sent[0]['title']);
        $this->assertSame('Tebenganmu cabut 30 menit lagi', $push->sent[1]['title']);
        $this->assertStringContainsString('Mikail Samyth', $push->sent[0]['body']);
        $this->assertStringContainsString('Halte Trans Padang Ulak Karang', $push->sent[0]['body']);
        $this->assertSame(['type' => 'booking', 'id' => (string) $dueSoon->id], $push->sent[0]['data']);

        $this->assertSame(['type' => 'booking', 'id' => (string) $atBoundary->id], $push->sent[1]['data']);
        $this->assertNotNull($dueSoon->fresh()->reminded_at);
        $this->assertNotNull($atBoundary->fresh()->reminded_at);

        // Jalan lagi tidak boleh mengirim pengingat kedua untuk pesanan yang sama.
        $this->artisan('bookings:remind')->assertExitCode(0);
        $this->assertCount(2, $push->sent);
    }

    public function test_skips_non_accepted_completed_departed_or_distant_bookings(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-14 07:05:00', 'Asia/Jakarta'));
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);

        $user = User::factory()->create();
        Device::create(['user_id' => $user->id, 'token' => 'hp-penumpang-2', 'platform' => 'android']);
        $ride = Ride::factory()->create();

        $waiting = Booking::factory()->for($ride)->for($user)->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.20',
            'status' => Booking::STATUS_WAITING,
        ]);
        $rejected = Booking::factory()->for($ride)->for($user)->rejected()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.20',
        ]);
        $cancelled = Booking::factory()->for($ride)->for($user)->cancelled()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.20',
        ]);
        $completed = Booking::factory()->for($ride)->for($user)->accepted()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.20',
            'trip_status' => Booking::TRIP_COMPLETED,
        ]);
        $departedNow = Booking::factory()->for($ride)->for($user)->accepted()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.05',
        ]);
        $departedEarlier = Booking::factory()->for($ride)->for($user)->accepted()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.00',
        ]);
        $tooFar = Booking::factory()->for($ride)->for($user)->accepted()->create([
            'trip_date' => '2026-12-14',
            'departure_time' => '07.40',
        ]);

        $this->artisan('bookings:remind')->assertExitCode(0);

        $this->assertSame([], $push->sent);
        foreach ([$waiting, $rejected, $cancelled, $completed, $departedNow, $departedEarlier, $tooFar] as $booking) {
            $this->assertNull($booking->fresh()->reminded_at);
        }
    }

    public function test_reminds_booking_across_midnight_window(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-12-14 23:45:00', 'Asia/Jakarta'));
        $push = new FakePushSender;
        $this->app->instance(PushSender::class, $push);

        $user = User::factory()->create();
        Device::create(['user_id' => $user->id, 'token' => 'hp-malam', 'platform' => 'android']);

        $midnightBooking = Booking::factory()->for($user)->accepted()->create([
            'trip_date' => '2026-12-15',
            'departure_time' => '00.10',
            'driver_name' => 'Mikail Samyth',
            'pickup_location' => 'Gerbang Unand',
        ]);

        $this->artisan('bookings:remind')->assertExitCode(0);

        $this->assertCount(1, $push->sent);
        $this->assertSame(['type' => 'booking', 'id' => (string) $midnightBooking->id], $push->sent[0]['data']);
        $this->assertNotNull($midnightBooking->fresh()->reminded_at);
    }

    public function test_command_is_scheduled_every_five_minutes(): void
    {
        $events = collect(app(Schedule::class)->events())
            ->filter(fn ($event) => str_contains((string) $event->command, 'bookings:remind'));

        $this->assertCount(1, $events);
        $this->assertSame('*/5 * * * *', $events->first()->expression);
    }
}
