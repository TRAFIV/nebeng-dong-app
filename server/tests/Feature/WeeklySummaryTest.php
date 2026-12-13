<?php

namespace Tests\Feature;

use App\Models\Device;
use App\Models\Ride;
use App\Models\Trip;
use App\Models\User;
use App\Services\Push\PushSender;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\Support\FakePushSender;
use Tests\TestCase;

class WeeklySummaryTest extends TestCase
{
    use RefreshDatabase;

    private FakePushSender $push;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-12-13 12:00:00 UTC'));
        $this->push = new FakePushSender;
        $this->app->instance(PushSender::class, $this->push);
    }

    public function test_only_completed_trips_in_current_week_are_sent_once_per_passenger(): void
    {
        $user = $this->account('satu');
        foreach (['2026-12-06', '2026-12-07', '2026-12-10', '2026-12-13', '2026-12-14'] as $day) {
            $this->trip($user, $day);
        }
        $this->trip($user, '2026-12-09', 9000, 'scheduled');
        $this->trip($this->account('dua'), '2026-12-11', 7000);
        $this->trip($this->account('admin', User::ROLE_ADMIN), '2026-12-11');
        $this->account('kosong');

        $this->artisan('summary:send')->assertSuccessful();
        $this->artisan('summary:send')->assertSuccessful();
        $this->assertCount(2, $this->push->sent);
        $this->assertSame('satu', $this->push->sent[0]['token']);
        $this->assertSame(['type' => 'summary', 'id' => '20261207'], $this->push->sent[0]['data']);
        $this->assertSame('Minggu ini kamu nebeng 3x, total ongkos Rp15.000', $this->push->sent[0]['body']);
        $this->assertSame('Minggu ini kamu nebeng 1x, total ongkos Rp7.000', $this->push->sent[1]['body']);

        $this->travelTo(Carbon::parse('2026-12-13 17:01:00 UTC'));
        $this->artisan('summary:send')->assertSuccessful();
        $this->assertCount(3, $this->push->sent);
        $this->assertSame('20261214', $this->push->sent[2]['data']['id']);
    }

    public function test_unknown_fares_are_not_presented_as_free_or_as_a_complete_total(): void
    {
        $user = $this->account('campur');
        $this->trip($user, '2026-12-08', 0);
        $this->trip($user, '2026-12-09');
        $this->trip($this->account('belum'), '2026-12-08', 0);
        $this->artisan('summary:send')->assertSuccessful();
        $this->assertSame('Minggu ini kamu nebeng 2x. Ongkos tercatat Rp5.000, 1 perjalanan belum diatur ongkosnya.', $this->push->sent[0]['body']);
        $this->assertSame('Minggu ini kamu nebeng 1x. Ongkos belum diatur.', $this->push->sent[1]['body']);
    }

    public function test_passenger_can_retry_after_registering_a_device(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PASSENGER]);
        $this->trip($user, '2026-12-10');
        $this->artisan('summary:send')->assertSuccessful();
        $this->assertDatabaseCount('weekly_summaries', 0);
        Device::create(['user_id' => $user->id, 'token' => 'baru']);
        $this->artisan('summary:send')->assertSuccessful();
        $this->assertCount(1, $this->push->sent);
    }

    public function test_schedule_runs_at_seven_pm_jakarta_on_sunday(): void
    {
        $event = app(Schedule::class)->dueEvents($this->app)->first(fn ($event) => str_contains($event->command, 'summary:send'));
        $this->assertNotNull($event);
        $this->travel(1)->minutes();
        $this->assertFalse($event->isDue($this->app));
        $this->travelTo(Carbon::parse('2026-12-14 12:00:00 UTC'));
        $this->assertFalse($event->isDue($this->app));
    }

    private function account(string $token, string $role = User::ROLE_PASSENGER): User
    {
        $user = User::factory()->create(['role' => $role]);
        Device::create(['user_id' => $user->id, 'token' => $token]);

        return $user;
    }

    private function trip(User $user, string $date, int $fare = 5000, string $status = 'completed'): void
    {
        $ride = Ride::factory()->create();
        Trip::create([
            'passenger_id' => $user->id, 'ride_id' => $ride->id, 'driver_id' => $ride->driver_id,
            'origin' => $ride->origin_label, 'destination' => $ride->destination_label,
            'trip_date' => $date, 'status' => $status, 'fare' => $fare,
        ]);
    }
}
