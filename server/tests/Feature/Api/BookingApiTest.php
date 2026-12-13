<?php

namespace Tests\Feature\Api;

use App\Models\Booking;
use App\Models\Ride;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

/** Modul 2 (Taris). Kontrak: docs/api/kontrak-api.md bagian 4.2. */
class BookingApiTest extends TestCase
{
    use RefreshDatabase;

    private function passenger(): User
    {
        return User::factory()->create();
    }

    private function tokenFor(User $user): string
    {
        return $user->createToken('test')->plainTextToken;
    }

    /** Membuat rute aktif yang jalan setiap hari (1..7) agar tes tanggal stabil. */
    private function dailyRide(array $overrides = []): Ride
    {
        return Ride::factory()->create(array_merge([
            'schedule' => 'Setiap hari',
            'schedule_days' => [1, 2, 3, 4, 5, 6, 7],
            'seat_capacity' => 2,
            'seats_available' => 2,
            'is_active' => true,
        ], $overrides));
    }

    public function test_bookings_require_login(): void
    {
        $this->getJson('/api/v1/bookings')
            ->assertStatus(401)
            ->assertExactJson(['message' => 'Sesi kamu berakhir. Silakan masuk lagi.']);
    }

    public function test_bookings_follow_the_api_contract_and_only_show_the_owners(): void
    {
        $owner = $this->passenger();
        $other = $this->passenger();
        $ride = $this->dailyRide();

        Booking::factory()->for($owner)->for($ride)->accepted()->create([
            'pickup_location' => 'Halte Trans Padang Ulak Karang',
            'fare_per_person' => 5000,
        ]);
        Booking::factory()->for($other)->for($ride)->create();

        $response = $this->withToken($this->tokenFor($owner))->getJson('/api/v1/bookings');

        $response->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonStructure(['data' => [[
                'id', 'ride_id', 'cost_share_id', 'trip_id',
                'driver' => ['name', 'rating', 'trip_count', 'vehicle_type'],
                'origin', 'destination', 'trip_date', 'departure_time',
                'seats', 'fare_per_person', 'pickup_location', 'pickup_lat', 'pickup_lng',
                'note', 'status', 'trip_status',
                'created_at', 'decided_at', 'cancelled_at', 'updated_at',
            ]]])
            ->assertJsonPath('data.0.status', Booking::STATUS_ACCEPTED)
            ->assertJsonPath('data.0.trip_status', Booking::TRIP_SCHEDULED)
            ->assertJsonPath('data.0.cost_share_id', null)
            ->assertJsonPath('data.0.trip_id', null)
            ->assertJsonPath('data.0.seats', 1);
    }

    public function test_show_booking_allows_owner_and_returns_404_when_missing(): void
    {
        $owner = $this->passenger();
        $booking = Booking::factory()->for($owner)->for($this->dailyRide())->create();

        $this->withToken($this->tokenFor($owner))
            ->getJson("/api/v1/bookings/{$booking->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $booking->id);

        $this->withToken($this->tokenFor($owner))
            ->getJson('/api/v1/bookings/9999')
            ->assertStatus(404)
            ->assertExactJson(['message' => 'Data tidak ditemukan.']);
    }

    public function test_show_booking_forbids_stranger(): void
    {
        $owner = $this->passenger();
        $stranger = $this->passenger();
        $booking = Booking::factory()->for($owner)->for($this->dailyRide())->create();

        $this->withToken($this->tokenFor($stranger))
            ->getJson("/api/v1/bookings/{$booking->id}")
            ->assertStatus(403);
    }

    public function test_store_creates_waiting_booking_without_reducing_seats(): void
    {
        $passenger = $this->passenger();
        $ride = $this->dailyRide(['seat_capacity' => 2]);
        $tripDate = Carbon::today()->addDays(2)->toDateString();

        $response = $this->withToken($this->tokenFor($passenger))->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => $tripDate,
            'seats' => 1,
            'pickup_location' => 'Depan Gerbang Unand',
            'pickup_lat' => -0.9148733,
            'pickup_lng' => 100.4627099,
            'note' => 'Pakai jaket merah',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.status', Booking::STATUS_WAITING)
            ->assertJsonPath('data.trip_status', Booking::TRIP_SCHEDULED)
            ->assertJsonPath('data.trip_date', $tripDate)
            ->assertJsonPath('data.seats', 1)
            ->assertJsonPath('data.pickup_location', 'Depan Gerbang Unand')
            ->assertJsonPath('data.decided_at', null)
            ->assertJsonPath('data.cancelled_at', null);

        // Pesanan waiting tidak mengurangi kuota kursi.
        $this->assertSame(2, $ride->seatsLeftOn($tripDate));
    }

    public function test_store_validates_trip_date_schedule_days_and_inputs(): void
    {
        $passenger = $this->passenger();
        $token = $this->tokenFor($passenger);

        // Tanggal kemarin → 422.
        $ride = $this->dailyRide();
        $this->withToken($token)->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => Carbon::yesterday()->toDateString(),
            'pickup_location' => 'Gerbang Utama',
        ])->assertStatus(422)->assertJsonValidationErrors('trip_date');

        // Lebih dari 7 hari ke depan → 422.
        $this->withToken($token)->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => Carbon::today()->addDays(8)->toDateString(),
            'pickup_location' => 'Gerbang Utama',
        ])->assertStatus(422)->assertJsonValidationErrors('trip_date');

        // Tidak sesuai hari jalan rute (`schedule_days`) → 422.
        $tomorrow = Carbon::tomorrow();
        $otherDay = ($tomorrow->dayOfWeekIso % 7) + 1;
        $restrictedRide = $this->dailyRide(['schedule_days' => [$otherDay]]);
        $this->withToken($token)->postJson('/api/v1/bookings', [
            'ride_id' => $restrictedRide->id,
            'trip_date' => $tomorrow->toDateString(),
            'pickup_location' => 'Gerbang Utama',
        ])->assertStatus(422)->assertJsonValidationErrors('trip_date');

        // Titik jemput terlalu pendek & koordinat pincang → 422.
        $this->withToken($token)->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => $tomorrow->toDateString(),
            'pickup_location' => 'AB',
            'pickup_lat' => -0.91,
        ])->assertStatus(422)->assertJsonValidationErrors(['pickup_location', 'pickup_lng']);
    }

    public function test_seats_left_on_isolates_bookings_on_different_dates(): void
    {
        $ride = $this->dailyRide(['seat_capacity' => 2]);
        $dateA = Carbon::today()->addDay()->toDateString();
        $dateB = Carbon::today()->addDays(2)->toDateString();

        // 2 kursi diterima di tanggal A → tanggal A penuh (0), tanggal B masih utuh (2).
        Booking::factory()->for($ride)->accepted()->create([
            'trip_date' => $dateA,
            'seats' => 1,
        ]);
        Booking::factory()->for($ride)->accepted()->create([
            'trip_date' => $dateA,
            'seats' => 1,
        ]);
        // Pesanan waiting di tanggal B tidak mengurangi kuota tanggal B.
        Booking::factory()->for($ride)->create([
            'trip_date' => $dateB,
            'seats' => 1,
            'status' => Booking::STATUS_WAITING,
        ]);

        $this->assertSame(0, $ride->seatsLeftOn($dateA));
        $this->assertSame(2, $ride->seatsLeftOn($dateB));

        // Penumpang baru ditolak 409 pada tanggal A, tetapi tetap bisa pesan di tanggal B.
        $passenger = $this->passenger();
        $token = $this->tokenFor($passenger);

        $this->withToken($token)->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => $dateA,
            'pickup_location' => 'Halte Ulak Karang',
        ])->assertStatus(409)
            ->assertExactJson(['message' => 'Kursi untuk tanggal ini sudah penuh.']);

        $this->withToken($token)->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => $dateB,
            'pickup_location' => 'Halte Ulak Karang',
        ])->assertCreated();
    }

    public function test_store_rejects_duplicate_active_booking_on_same_ride_and_date(): void
    {
        $passenger = $this->passenger();
        $ride = $this->dailyRide(['seat_capacity' => 3]);
        $tripDate = Carbon::tomorrow()->toDateString();

        Booking::factory()->for($passenger)->for($ride)->create([
            'trip_date' => $tripDate,
            'status' => Booking::STATUS_WAITING,
        ]);

        $this->withToken($this->tokenFor($passenger))->postJson('/api/v1/bookings', [
            'ride_id' => $ride->id,
            'trip_date' => $tripDate,
            'pickup_location' => 'Depan Gerbang',
        ])->assertStatus(409);
    }

    public function test_cancel_booking_forbids_stranger(): void
    {
        $owner = $this->passenger();
        $stranger = $this->passenger();
        $ride = $this->dailyRide(['seat_capacity' => 1]);
        $accepted = Booking::factory()->for($owner)->for($ride)->accepted()->create([
            'trip_date' => Carbon::tomorrow()->toDateString(),
            'seats' => 1,
        ]);

        $this->withToken($this->tokenFor($stranger))
            ->postJson("/api/v1/bookings/{$accepted->id}/cancel")
            ->assertStatus(403);

        $this->assertSame(Booking::STATUS_ACCEPTED, $accepted->fresh()->status);
    }

    public function test_cancel_booking_restores_quota_and_rejects_invalid_states(): void
    {
        $owner = $this->passenger();
        $ride = $this->dailyRide(['seat_capacity' => 1]);
        $tripDate = Carbon::tomorrow()->toDateString();

        $accepted = Booking::factory()->for($owner)->for($ride)->accepted()->create([
            'trip_date' => $tripDate,
            'seats' => 1,
        ]);
        $this->assertSame(0, $ride->seatsLeftOn($tripDate));

        // Pemilik membatalkan → 200 dan kuota tanggal itu kembali tersedia.
        $this->withToken($this->tokenFor($owner))
            ->postJson("/api/v1/bookings/{$accepted->id}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', Booking::STATUS_CANCELLED);

        $this->assertNotNull($accepted->fresh()->cancelled_at);
        $this->assertSame(1, $ride->seatsLeftOn($tripDate));

        // Dibatalkan ulang → 409.
        $this->withToken($this->tokenFor($owner))
            ->postJson("/api/v1/bookings/{$accepted->id}/cancel")
            ->assertStatus(409);

        // Ditolak atau perjalanan selesai → 409.
        $rejected = Booking::factory()->for($owner)->for($ride)->rejected()->create();
        $completed = Booking::factory()->for($owner)->for($ride)->completed()->create();

        $this->withToken($this->tokenFor($owner))
            ->postJson("/api/v1/bookings/{$rejected->id}/cancel")
            ->assertStatus(409);
        $this->withToken($this->tokenFor($owner))
            ->postJson("/api/v1/bookings/{$completed->id}/cancel")
            ->assertStatus(409);
    }
}
