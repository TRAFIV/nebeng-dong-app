<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\ConflictException;
use App\Http\Controllers\Controller;
use App\Http\Resources\CostShareResource;
use App\Models\CostShare;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class CostShareController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $shares = CostShare::query()
            ->mine($request->user())
            ->orderByDesc('trip_date')
            ->get();

        return CostShareResource::collection($shares);
    }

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
