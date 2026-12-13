<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\ConflictException;
use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Ride;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

/**
 * Modul 2 (Taris). Kontrak: docs/api/kontrak-api.md bagian 4.2.
 */
class BookingController extends Controller
{
    /** GET /api/v1/bookings — daftar pesanan milik penumpang yang masuk, terbaru dulu. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $bookings = Booking::query()
            ->mine($request->user())
            ->with('trip.rating')
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->get();

        return BookingResource::collection($bookings);
    }

    /** GET /api/v1/bookings/{booking} — detail satu pesanan milik sendiri. */
    public function show(Request $request, Booking $booking): BookingResource
    {
        abort_if($booking->user_id !== $request->user()->id, 403);

        return new BookingResource($booking->load(['ride', 'trip.rating']));
    }

    /**
     * POST /api/v1/bookings — mengajukan permintaan tebengan baru dengan status
     * awal `waiting` (belum mengurangi kuota kursi sampai diterima admin).
     */
    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'ride_id' => ['required', 'integer', 'exists:rides,id'],
            'trip_date' => ['required', 'date_format:Y-m-d'],
            'seats' => ['nullable', 'integer', 'min:1', 'max:10'],
            'pickup_location' => ['required', 'string', 'min:3', 'max:255'],
            'pickup_lat' => ['nullable', 'numeric', 'between:-90,90', 'required_with:pickup_lng'],
            'pickup_lng' => ['nullable', 'numeric', 'between:-180,180', 'required_with:pickup_lat'],
            'note' => ['nullable', 'string', 'min:3', 'max:200'],
        ], [
            'ride_id.required' => 'Tebengan wajib dipilih.',
            'ride_id.integer' => 'ID tebengan tidak valid.',
            'ride_id.exists' => 'Tebengan tidak ditemukan.',
            'trip_date.required' => 'Tanggal berangkat wajib diisi.',
            'trip_date.date_format' => 'Tanggal berangkat harus berformat TTTT-BB-HH, contoh 2026-12-12.',
            'seats.integer' => 'Jumlah kursi harus berupa angka.',
            'seats.min' => 'Minimal pesan 1 kursi.',
            'seats.max' => 'Maksimal pesan 10 kursi.',
            'pickup_location.required' => 'Titik jemput wajib diisi.',
            'pickup_location.min' => 'Titik jemput minimal 3 karakter.',
            'pickup_location.max' => 'Titik jemput maksimal 255 karakter.',
            'pickup_lat.numeric' => 'Koordinat lintang titik jemput tidak valid.',
            'pickup_lat.between' => 'Koordinat lintang titik jemput tidak valid.',
            'pickup_lat.required_with' => 'Koordinat titik jemput harus lengkap (lintang dan bujur).',
            'pickup_lng.numeric' => 'Koordinat bujur titik jemput tidak valid.',
            'pickup_lng.between' => 'Koordinat bujur titik jemput tidak valid.',
            'pickup_lng.required_with' => 'Koordinat titik jemput harus lengkap (lintang dan bujur).',
            'note.min' => 'Catatan minimal 3 karakter bila diisi.',
            'note.max' => 'Catatan maksimal 200 karakter.',
        ]);

        /** @var Ride $ride */
        $ride = Ride::with('driver')->findOrFail($validated['ride_id']);
        if (! $ride->is_active) {
            throw ValidationException::withMessages([
                'ride_id' => 'Tebengan ini sudah tidak aktif.',
            ]);
        }

        $tripDate = Carbon::createFromFormat('Y-m-d', $validated['trip_date'])->startOfDay();
        $today = Carbon::today();
        $maxDate = Carbon::today()->addDays(7);
        if ($tripDate->lt($today) || $tripDate->gt($maxDate)) {
            throw ValidationException::withMessages([
                'trip_date' => 'Tanggal berangkat harus dari hari ini sampai maksimal 7 hari ke depan.',
            ]);
        }

        if (! $ride->runsOnDate($tripDate)) {
            throw ValidationException::withMessages([
                'trip_date' => 'Tebengan ini tidak beroperasi pada hari tersebut.',
            ]);
        }

        if ($ride->departsAt($tripDate)->isPast()) {
            throw ValidationException::withMessages([
                'trip_date' => 'Tebengan ini sudah berangkat hari ini. Pilih tanggal lain, ya.',
            ]);
        }

        if (isset($validated['pickup_lat'], $validated['pickup_lng'])) {
            $meters = $ride->metersFromRoute((float) $validated['pickup_lat'], (float) $validated['pickup_lng']);
            if ($meters > Ride::PICKUP_MAX_METERS) {
                throw ValidationException::withMessages([
                    'pickup_location' => 'Titik jemput terlalu jauh dari jalur tebengan. Pilih yang maksimal '
                        .Ride::PICKUP_MAX_METERS.' m dari jalurnya, ya.',
                ]);
            }
        }

        $seats = (int) ($validated['seats'] ?? 1);
        if ($seats > $ride->seat_capacity) {
            throw ValidationException::withMessages([
                'seats' => 'Jumlah kursi melebihi kapasitas kendaraan.',
            ]);
        }

        if ($ride->seatsLeftOn($tripDate) < $seats) {
            throw new ConflictException('Kursi untuk tanggal ini sudah penuh.');
        }

        $hasActiveDuplicate = Booking::query()
            ->mine($request->user())
            ->where('ride_id', $ride->id)
            ->whereDate('trip_date', $tripDate->toDateString())
            ->whereIn('status', [Booking::STATUS_WAITING, Booking::STATUS_ACCEPTED])
            ->exists();

        if ($hasActiveDuplicate) {
            throw new ConflictException('Kamu sudah punya pesanan aktif untuk tebengan di tanggal ini.');
        }

        $note = isset($validated['note']) ? trim($validated['note']) : null;

        $booking = Booking::create([
            'user_id' => $request->user()->id,
            'ride_id' => $ride->id,
            'cost_share_id' => null,
            'trip_id' => null,
            'trip_date' => $tripDate->toDateString(),
            'seats' => $seats,
            'pickup_location' => trim($validated['pickup_location']),
            'pickup_lat' => isset($validated['pickup_lat']) ? (float) $validated['pickup_lat'] : null,
            'pickup_lng' => isset($validated['pickup_lng']) ? (float) $validated['pickup_lng'] : null,
            'note' => $note === '' ? null : $note,
            'status' => Booking::STATUS_WAITING,
            'trip_status' => Booking::TRIP_SCHEDULED,
            'driver_name' => $ride->driver->name,
            'driver_rating' => $ride->driver->rating,
            'driver_trip_count' => $ride->driver->trip_count,
            'vehicle_type' => $ride->driver->vehicle_type ?? 'car',
            'origin' => $ride->origin_label,
            'destination' => $ride->destination_label,
            'departure_time' => $ride->departure_time,
            'fare_per_person' => $ride->fare_per_person,
        ]);

        return (new BookingResource($booking))
            ->response()
            ->setStatusCode(201);
    }

    /** POST /api/v1/bookings/{booking}/cancel — penumpang membatalkan pesanan aktif. */
    public function cancel(Request $request, Booking $booking): BookingResource
    {
        abort_if($booking->user_id !== $request->user()->id, 403);

        $booking->cancel();

        return new BookingResource($booking);
    }
}
