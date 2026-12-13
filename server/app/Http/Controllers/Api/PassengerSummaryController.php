<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\CostShare;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PassengerSummaryController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        abort_unless($request->user()->role === User::ROLE_PASSENGER, 403, 'Hanya untuk penumpang.');
        $trips = Trip::where('passenger_id', $request->user()->id)->where('status', 'completed');

        return response()->json(['data' => [
            'completed_trips' => (clone $trips)->count(),
            'rated_trips' => (clone $trips)->whereHas('rating')->count(),
            // Ongkos perjalanan selesai adalah tagihan, bukan pembayaran terkonfirmasi.
            'total_trip_fare' => (int) (clone $trips)->sum('fare'),
            // Hanya pembayaran yang sudah dikonfirmasi admin (Modul 3).
            'confirmed_paid' => (int) CostShare::where('user_id', $request->user()->id)
                ->where('payment_status', CostShare::PAYMENT_CONFIRMED)
                ->sum('fare_per_person'),
            'cost_summary_available' => true,
        ]]);
    }
}
