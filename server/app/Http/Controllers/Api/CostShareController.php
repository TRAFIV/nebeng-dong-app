<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\ConflictException;
use App\Http\Controllers\Controller;
use App\Http\Resources\CostShareResource;
use App\Models\CostShare;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * Modul 3 (Shiddiq). Kontrak: docs/api/kontrak-api.md bagian 4.1.
 */
class CostShareController extends Controller
{
    /** GET /api/v1/cost-shares — ongkos milik penumpang yang masuk, terbaru dulu. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $shares = CostShare::query()
            ->mine($request->user())
            ->orderByDesc('trip_date')
            ->get();

        return CostShareResource::collection($shares);
    }

    /**
     * POST /api/v1/cost-shares/{costShare}/declare-payment — deklarasi
     * "Sudah bayar" di luar aplikasi. Idempotent saat sudah menunggu
     * konfirmasi; konfirmasi sesungguhnya wewenang admin di panel.
     */
    public function declarePayment(Request $request, CostShare $costShare): CostShareResource
    {
        abort_if($costShare->user_id !== $request->user()->id, 403);

        if ($costShare->payment_status === CostShare::PAYMENT_AWAITING_CONFIRMATION) {
            return new CostShareResource($costShare);
        }
        if ($costShare->payment_status === CostShare::PAYMENT_CONFIRMED) {
            throw new ConflictException('Pembayaran ini udah terkonfirmasi.');
        }
        if ($costShare->trip_status !== CostShare::TRIP_COMPLETED) {
            throw new ConflictException('Lapor bayar bisa setelah perjalanan selesai, ya.');
        }
        if ($costShare->fare_per_person === null) {
            throw new ConflictException('Ongkos belum diatur penyedia, jadi belum bisa lapor bayar.');
        }

        $costShare->update([
            'payment_status' => CostShare::PAYMENT_AWAITING_CONFIRMATION,
            'declared_at' => now(),
        ]);

        return new CostShareResource($costShare);
    }
}
