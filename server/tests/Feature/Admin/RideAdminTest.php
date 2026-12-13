<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Rides\Pages\CreateRide;
use App\Filament\Resources\Rides\Pages\EditRide;
use App\Filament\Resources\Rides\Pages\ListRides;
use App\Models\Booking;
use App\Models\Driver;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Livewire\Livewire;
use Tests\TestCase;

/** Admin memposting rute atas nama pengemudi (pemicu Modul 1). */
class RideAdminTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create(['role' => User::ROLE_ADMIN]);
    }

    /** Isian form yang benar; tiap tes mengubah sebagian. */
    private function validForm(Driver $driver): array
    {
        return [
            'driver_id' => $driver->id,
            'schedule_kind' => Ride::KIND_WEEKLY,
            'schedule_days' => ['1', '2', '3', '4', '5'],
            'departure_time' => '07:30',
            'is_active' => true,
            'seat_capacity' => 3,
            'fare_per_person' => 5000,
            'origin_label' => 'Jl. Khatib Sulaiman',
            'origin_address' => 'Padang',
            'origin_lat' => -0.9099249,
            'origin_lng' => 100.3548088,
            'destination_label' => 'Kampus Unand Limau Manis',
            'destination_address' => null,
            'destination_lat' => -0.9148733,
            'destination_lng' => 100.4627099,
            'route_coordinates' => '[[100.3548088, -0.9099249], [100.4627099, -0.9148733]]',
            'route_distance_m' => 16812,
            'route_duration_s' => 1168,
        ];
    }

    public function test_only_admins_can_open_the_panel(): void
    {
        $this->actingAs($this->admin())->get('/admin/rides')->assertOk();
        $this->actingAs(User::factory()->create())->get('/admin/rides')->assertForbidden();
    }

    public function test_admin_posts_a_ride_that_the_app_receives(): void
    {
        $this->actingAs($this->admin());
        $driver = Driver::factory()->create(['name' => 'Taris Rafivdean']);

        Livewire::test(CreateRide::class)
            ->fillForm($this->validForm($driver))
            ->call('create')
            ->assertHasNoFormErrors();

        $ride = Ride::sole();
        $this->assertSame([[100.3548088, -0.9099249], [100.4627099, -0.9148733]], $ride->route_coordinates);
        // Rute baru belum dipesan: sisa kursi = kapasitas; jam disimpan "07.30".
        $this->assertSame(3, $ride->seatsLeftOn($ride->nextRunDate()));
        $this->assertSame('07.30', $ride->departure_time);
        $this->getJson('/api/v1/rides')
            ->assertJsonPath('data.0.driver.name', 'Taris Rafivdean')
            ->assertJsonPath('data.0.departure_time', '07.30');
    }

    public function test_form_rejects_invalid_time_and_route(): void
    {
        $this->actingAs($this->admin());
        $form = $this->validForm(Driver::factory()->create());

        Livewire::test(CreateRide::class)
            ->fillForm([
                ...$form,
                'departure_time' => '7:30',
                'origin_lat' => null,
                'route_coordinates' => '[[100.35, -0.90]]',
            ])
            ->call('create')
            ->assertHasFormErrors(['departure_time', 'origin_lat', 'route_coordinates']);

        $this->assertSame(0, Ride::count());
    }

    public function test_edit_keeps_time_format_and_seats_follow_bookings(): void
    {
        $this->actingAs($this->admin());
        $ride = Ride::factory()->create(['departure_time' => '16.00', 'seat_capacity' => 3, 'fare_per_person' => 0]);

        Livewire::test(EditRide::class, ['record' => $ride->getRouteKey()])
            ->assertFormSet(['departure_time' => '16:00', 'fare_per_person' => null])
            // Sisa kursi tidak diketik admin lagi; dihitung dari pesanan.
            ->assertFormFieldDoesNotExist('seats_available')
            ->fillForm(['departure_time' => '17:15', 'seat_capacity' => 2, 'fare_per_person' => null])
            ->call('save')
            ->assertHasNoFormErrors();

        $ride->refresh();
        $this->assertSame('17.15', $ride->departure_time);
        $this->assertSame(2, $ride->seatsLeftOn($ride->nextRunDate()));
        $this->assertSame(0, $ride->fare_per_person);
    }

    public function test_ride_with_trips_cannot_be_deleted(): void
    {
        $this->actingAs($this->admin());
        $used = Ride::factory()->create();
        Booking::factory()->for($used)->create()->accept();
        $unused = Ride::factory()->create();

        Livewire::test(EditRide::class, ['record' => $used->getRouteKey()])
            ->callAction('delete')
            ->assertNotified('Rute ini sudah punya perjalanan');
        Livewire::test(EditRide::class, ['record' => $unused->getRouteKey()])->callAction('delete');

        $this->assertModelExists($used);
        $this->assertModelMissing($unused);
    }

    public function test_list_tabs_separate_full_and_unpriced_rides(): void
    {
        $this->actingAs($this->admin());
        $full = Ride::factory()->full()->create();
        $unpriced = Ride::factory()->create(['fare_per_person' => 0]);
        $hidden = Ride::factory()->create(['is_active' => false]);

        Livewire::test(ListRides::class, ['activeTab' => 'penuh'])
            ->assertCanSeeTableRecords([$full])
            ->assertCanNotSeeTableRecords([$unpriced, $hidden]);
        Livewire::test(ListRides::class, ['activeTab' => 'tanpa-ongkos'])
            ->assertCanSeeTableRecords([$unpriced])
            ->assertCanNotSeeTableRecords([$hidden]);
        Livewire::test(ListRides::class, ['activeTab' => 'disembunyikan'])
            ->assertCanSeeTableRecords([$hidden])
            ->assertCanNotSeeTableRecords([$full]);
    }

    public function test_schedule_label_follows_checked_days_and_motor_has_one_seat(): void
    {
        $this->actingAs($this->admin());

        Livewire::test(CreateRide::class)
            ->fillForm([...$this->validForm(Driver::factory()->create()), 'schedule_days' => ['6', '7']])
            ->call('create')
            ->assertHasNoFormErrors();
        $ride = Ride::sole();
        $this->assertSame([6, 7], $ride->schedule_days);
        $this->assertSame('Sabtu, Minggu', $ride->schedule);

        Livewire::test(CreateRide::class)
            ->fillForm($this->validForm(Driver::factory()->motor()->create()))
            ->call('create')
            ->assertHasFormErrors(['seat_capacity']);

        // Mobil 7 kursi: paling banyak 6 penumpang.
        $car = fn (int $seats) => Livewire::test(CreateRide::class)
            ->fillForm([...$this->validForm(Driver::factory()->create()), 'seat_capacity' => $seats])
            ->call('create');
        $car(7)->assertHasFormErrors(['seat_capacity']);
        $this->assertSame(1, Ride::count());
        $car(6)->assertHasNoFormErrors();
        $this->assertSame(2, Ride::count());
    }

    public function test_empty_route_is_calculated_from_origin_and_destination(): void
    {
        Http::fake(['routing.openstreetmap.de/*' => Http::response([
            'code' => 'Ok',
            'routes' => [[
                'distance' => 16812.4,
                'duration' => 1168.2,
                'geometry' => ['coordinates' => [[100.3548088, -0.9099249], [100.40, -0.912], [100.4627099, -0.9148733]]],
            ]],
            'waypoints' => [['distance' => 12.3], ['distance' => 30.1]],
        ])]);
        $this->actingAs($this->admin());

        Livewire::test(CreateRide::class)
            ->fillForm([
                ...$this->validForm(Driver::factory()->create()),
                'route_coordinates' => null,
                'route_distance_m' => null,
                'route_duration_s' => null,
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $ride = Ride::sole();
        $this->assertCount(3, $ride->route_coordinates);
        $this->assertSame(16812, $ride->route_distance_m);
        $this->assertSame(1168, $ride->route_duration_s);
        Http::assertSent(fn ($request) => str_contains(
            $request->url(),
            '/route/v1/driving/100.3548088,-0.9099249;100.4627099,-0.9148733',
        ));
    }

    public function test_route_failure_stops_saving(): void
    {
        Http::fake(['routing.openstreetmap.de/*' => Http::response(['code' => 'NoRoute', 'routes' => []])]);
        $this->actingAs($this->admin());

        Livewire::test(CreateRide::class)
            ->fillForm([
                ...$this->validForm(Driver::factory()->create()),
                'route_coordinates' => null,
                'route_distance_m' => null,
                'route_duration_s' => null,
            ])
            ->call('create')
            ->assertNotified('Jalur belum bisa dihitung');

        $this->assertSame(0, Ride::count());
    }

    /** Isian "Sekali jalan" pada [date] jam [time]. */
    private function oneOffForm(string $date, string $time = '07:30'): array
    {
        $form = [...$this->validForm(Driver::factory()->create()), 'schedule_kind' => Ride::KIND_ONCE, 'run_date' => $date, 'departure_time' => $time];
        unset($form['schedule_days']);

        return $form;
    }

    public function test_admin_posts_a_one_off_ride_for_a_single_date(): void
    {
        // Jam tes: Selasa, 15 Desember 2026 pukul 06.00.
        $this->actingAs($this->admin());
        Livewire::test(CreateRide::class)
            ->assertFormSet(['schedule_kind' => Ride::KIND_ONCE])
            ->fillForm($this->oneOffForm('2026-12-17'))
            ->call('create')
            ->assertHasNoFormErrors();

        $ride = Ride::sole();
        $this->assertSame('2026-12-17', $ride->run_date->toDateString());
        $this->assertNull($ride->schedule_days);
        $this->assertSame('Kam, 17 Des', $ride->schedule);

        // Dibuka lagi: tanggalnya tidak bergeser, dan menyimpan ulang aman.
        $edit = Livewire::test(EditRide::class, ['record' => $ride->id]);
        $this->assertStringStartsWith('2026-12-17', $edit->get('data.run_date'));
        $edit->assertFormSet(['schedule_kind' => Ride::KIND_ONCE])->call('save')->assertHasNoFormErrors();
        $this->assertSame('2026-12-17', $ride->fresh()->run_date->toDateString());

        // Berubah jadi rutin: tanggalnya hilang, harinya dipakai.
        Livewire::test(EditRide::class, ['record' => $ride->id])
            ->fillForm(['schedule_kind' => Ride::KIND_WEEKLY])
            ->fillForm(['schedule_days' => ['1', '3']])
            ->call('save')
            ->assertHasNoFormErrors();
        $this->assertNull($ride->fresh()->run_date);
        $this->assertSame('Senin, Rabu', $ride->fresh()->schedule);

        // Dan kembali lagi jadi sekali jalan.
        Livewire::test(EditRide::class, ['record' => $ride->id])
            ->fillForm(['schedule_kind' => Ride::KIND_ONCE])
            ->fillForm(['run_date' => '2026-12-18'])
            ->call('save')
            ->assertHasNoFormErrors();
        $this->assertSame('Jum, 18 Des', $ride->fresh()->schedule);
        $this->assertNull($ride->fresh()->schedule_days);
    }

    public function test_one_off_ride_must_leave_in_the_future(): void
    {
        $this->actingAs($this->admin());
        $create = fn (string $date, string $time) => Livewire::test(CreateRide::class)->fillForm($this->oneOffForm($date, $time))->call('create');

        $create('2026-12-14', '07:30')->assertHasFormErrors(['run_date']);
        $create('2026-12-15', '05:59')->assertHasFormErrors(['departure_time']);
        $this->assertSame(0, Ride::count());
        $create('2026-12-15', '06:10')->assertHasNoFormErrors();

        // Yang sudah lewat masih bisa disunting, mis. ongkosnya.
        $this->travelTo('2026-12-16 09:00');
        $ride = Ride::sole();
        Livewire::test(EditRide::class, ['record' => $ride->id])
            ->fillForm(['fare_per_person' => 7000])
            ->call('save')
            ->assertHasNoFormErrors();
        $this->assertSame(7000, $ride->fresh()->fare_per_person);
        $this->assertSame('2026-12-15', $ride->fresh()->run_date->toDateString());
        Livewire::test(ListRides::class)
            ->assertCanSeeTableRecords([$ride])
            ->set('activeTab', 'tampil')->assertCanNotSeeTableRecords([$ride])
            ->set('activeTab', 'lewat')->assertCanSeeTableRecords([$ride]);
    }

    public function test_date_is_locked_while_passengers_have_booked_it(): void
    {
        $this->actingAs($this->admin());
        $ride = Ride::factory()->once('2026-12-17')->create();
        Booking::factory()->for($ride)->accepted()->create(['trip_date' => '2026-12-17']);

        Livewire::test(EditRide::class, ['record' => $ride->id])
            ->assertFormFieldIsDisabled('run_date')
            ->assertFormFieldIsDisabled('schedule_kind')
            ->fillForm(['fare_per_person' => 8000])
            ->call('save')
            ->assertHasNoFormErrors();
        $this->assertSame('2026-12-17', $ride->fresh()->run_date->toDateString());
        $this->assertSame(8000, $ride->fresh()->fare_per_person);
    }
}
