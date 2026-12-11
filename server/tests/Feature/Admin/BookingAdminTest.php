<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Bookings\Pages\ListBookings;
use App\Models\Booking;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Livewire\Livewire;
use Tests\TestCase;

/** Admin menerima atau menolak pesanan dengan pemeriksaan kuota per tanggal (Modul 2). */
class BookingAdminTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create(['role' => User::ROLE_ADMIN]);
    }

    public function test_only_admins_can_open_bookings_panel(): void
    {
        $this->actingAs($this->admin())->get('/admin/bookings')->assertOk();
        $this->actingAs(User::factory()->create())->get('/admin/bookings')->assertForbidden();
    }

    public function test_accept_and_reject_actions_only_appear_on_waiting_bookings(): void
    {
        $this->actingAs($this->admin());
        $ride = Ride::factory()->create(['seat_capacity' => 2]);
        $waiting = Booking::factory()->for($ride)->create(['status' => Booking::STATUS_WAITING]);
        $accepted = Booking::factory()->for($ride)->accepted()->create();

        Livewire::test(ListBookings::class)
            ->assertTableActionVisible('accept', $waiting)
            ->assertTableActionVisible('reject', $waiting)
            ->assertTableActionHidden('accept', $accepted)
            ->assertTableActionHidden('reject', $accepted);
    }

    public function test_admin_accept_checks_quota_per_date_and_rejects_when_full(): void
    {
        $this->actingAs($this->admin());
        $ride = Ride::factory()->create(['seat_capacity' => 1]);
        $dateA = Carbon::today()->addDay()->toDateString();
        $dateB = Carbon::today()->addDays(2)->toDateString();

        $firstOnA = Booking::factory()->for($ride)->create([
            'trip_date' => $dateA,
            'seats' => 1,
            'status' => Booking::STATUS_WAITING,
        ]);
        $secondOnA = Booking::factory()->for($ride)->create([
            'trip_date' => $dateA,
            'seats' => 1,
            'status' => Booking::STATUS_WAITING,
        ]);
        $firstOnB = Booking::factory()->for($ride)->create([
            'trip_date' => $dateB,
            'seats' => 1,
            'status' => Booking::STATUS_WAITING,
        ]);

        // Terima pesanan pertama di tanggal A → berhasil, sisa kursi tanggal A = 0.
        Livewire::test(ListBookings::class)->callTableAction('accept', $firstOnA);
        $this->assertSame(Booking::STATUS_ACCEPTED, $firstOnA->fresh()->status);
        $this->assertNotNull($firstOnA->fresh()->decided_at);
        $this->assertSame(0, $ride->seatsLeftOn($dateA));

        // Pesanan kedua di tanggal A ditolak karena kursi habis (tetap waiting).
        Livewire::test(ListBookings::class)->callTableAction('accept', $secondOnA);
        $this->assertSame(Booking::STATUS_WAITING, $secondOnA->fresh()->status);

        // Pesanan di tanggal B tetap bisa diterima karena beda tanggal tidak saling mengurangi kuota.
        Livewire::test(ListBookings::class)->callTableAction('accept', $firstOnB);
        $this->assertSame(Booking::STATUS_ACCEPTED, $firstOnB->fresh()->status);
        $this->assertSame(0, $ride->seatsLeftOn($dateB));
    }

    public function test_admin_reject_updates_status_without_consuming_seats(): void
    {
        $this->actingAs($this->admin());
        $ride = Ride::factory()->create(['seat_capacity' => 1]);
        $tripDate = Carbon::tomorrow()->toDateString();
        $waiting = Booking::factory()->for($ride)->create([
            'trip_date' => $tripDate,
            'seats' => 1,
            'status' => Booking::STATUS_WAITING,
        ]);

        Livewire::test(ListBookings::class)->callTableAction('reject', $waiting);

        $fresh = $waiting->fresh();
        $this->assertSame(Booking::STATUS_REJECTED, $fresh->status);
        $this->assertNotNull($fresh->decided_at);
        $this->assertSame(1, $ride->seatsLeftOn($tripDate));
    }
}
