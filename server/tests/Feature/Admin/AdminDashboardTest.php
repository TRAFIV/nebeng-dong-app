<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Drivers\Pages\CreateDriver;
use App\Filament\Resources\Drivers\Pages\EditDriver;
use App\Filament\Widgets\ActionQueueWidget;
use App\Models\Booking;
use App\Models\CostShare;
use App\Models\Driver;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

/** Beranda, tema, dan form pengemudi panel admin. */
class AdminDashboardTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create(['role' => User::ROLE_ADMIN, 'name' => 'Mikail Fadhilla']);
    }

    public function test_login_and_home_show_the_nebeng_dong_theme(): void
    {
        $this->get('/admin/login')
            ->assertOk()
            ->assertSee('Masuk ke panel Nebeng Dong')
            ->assertSee('nebeng-admin/admin.css', false)
            ->assertSee('nebeng-admin/si-titik.svg', false);

        $this->actingAs($this->admin())->get('/admin')
            ->assertOk()
            ->assertSee('Halo, Mikail 👋')
            ->assertSee('Perlu ditindak')
            ->assertSee('Ringkasan');
    }

    public function test_queue_lists_only_work_that_waits_for_the_admin(): void
    {
        $this->actingAs($this->admin());

        Livewire::test(ActionQueueWidget::class)->assertSee('Semua beres');

        Booking::factory()->count(3)->create();
        CostShare::factory()->for(Ride::factory())->awaitingConfirmation()->count(2)->create();
        CostShare::factory()->for(Ride::factory())->create(['trip_date' => now()->subDays(2)]);
        Ride::factory()->full()->create();
        Ride::factory()->create(['fare_per_person' => 0]);
        Ride::factory()->full()->create(['is_active' => false]);

        Livewire::test(ActionQueueWidget::class)
            ->assertSee('3 pesanan menunggu jawaban')
            ->assertSee('2 pembayaran menunggu konfirmasi')
            ->assertSee('1 perjalanan belum ditandai selesai')
            ->assertSee('1 rute kursinya habis')
            ->assertSee('1 rute belum ada ongkosnya')
            ->assertDontSee('Semua beres');
    }

    public function test_driver_stats_are_read_only(): void
    {
        $this->actingAs($this->admin());

        Livewire::test(CreateDriver::class)
            ->fillForm(['name' => 'Rani', 'vehicle_type' => Driver::VEHICLE_MOTOR])
            ->call('create')
            ->assertHasNoFormErrors();
        $driver = Driver::sole();
        $this->assertSame(Driver::VEHICLE_MOTOR, $driver->vehicle_type);
        $this->assertSame(0, $driver->trip_count);

        $driver->update(['rating' => 4.5, 'trip_count' => 7]);
        Livewire::test(EditDriver::class, ['record' => $driver->getRouteKey()])
            ->fillForm(['name' => 'Rani Putri', 'rating' => 1, 'trip_count' => 99])
            ->call('save')
            ->assertHasNoFormErrors();

        $driver->refresh();
        $this->assertSame('Rani Putri', $driver->name);
        $this->assertSame(7, $driver->trip_count);
        $this->assertEquals(4.5, (float) $driver->rating);
    }
}
