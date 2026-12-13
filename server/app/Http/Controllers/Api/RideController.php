<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\RideResource;
use App\Models\Ride;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Carbon;

/**
 * Modul 1 (Mikail) — contoh acuan endpoint untuk modul lain.
 * Kontrak: docs/api/kontrak-api.md bagian 3.
 */
class RideController extends Controller
{
    /**
     * GET /api/v1/rides[?date=YYYY-MM-DD] — rute aktif yang jalan dan masih
     * punya kursi pada tanggal itu. Tanpa `date`, sisa kursi dihitung untuk
     * tanggal jalan terdekat tiap rute. Pencocokan "searah" dihitung aplikasi,
     * jadi semua jalur dikirim.
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $validated = $request->validate(
            ['date' => ['nullable', 'date_format:Y-m-d']],
            ['date.date_format' => 'Tanggal harus berformat TTTT-BB-HH, contoh 2026-11-25.'],
        );

        $date = isset($validated['date'])
            ? Carbon::createFromFormat('Y-m-d', $validated['date'])->startOfDay()
            : null;

        $rides = Ride::query()
            ->offered()
            ->when($date, fn ($query) => $query->runsOn($date))
            ->with('driver')
            ->orderBy('departure_time')
            ->get()
            // Yang sudah cabut hari ini tidak ditawarkan lagi.
            ->reject(fn (Ride $ride) => $date !== null && $ride->departsAt($date)->isPast())
            // Hanya mengisi nilai untuk jawaban API, tidak disimpan.
            ->each(fn (Ride $ride) => $ride->seats_available = $ride->seatsLeftOn($date ?? $ride->nextRunDate()))
            ->filter(fn (Ride $ride) => $ride->seats_available > 0)
            ->values();

        return RideResource::collection($rides);
    }
}
