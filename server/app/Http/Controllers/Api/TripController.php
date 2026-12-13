<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\TripResource;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;

class TripController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        abort_unless($request->user()->role === User::ROLE_PASSENGER, 403, 'Hanya untuk penumpang.');
        $request->validate(['status' => ['nullable', 'in:completed,scheduled']], [
            'status.in' => 'Status perjalanan tidak valid.',
        ]);

        return TripResource::collection(Trip::with(['driver', 'rating'])
            ->where('passenger_id', $request->user()->id)
            ->when($request->filled('status'), fn ($q) => $q->where('status', $request->string('status')->toString()))
            ->orderByDesc('trip_date')->orderByDesc('id')->get());
    }

    public function rate(Request $request, int $trip): TripResource
    {
        abort_unless($request->user()->role === User::ROLE_PASSENGER, 403, 'Hanya untuk penumpang.');
        $input = $request->validate([
            'score' => ['required', 'integer', 'between:1,5'],
            'comment' => ['nullable', 'string', 'max:200'],
        ], [
            'score.required' => 'Pilih bintang dulu, ya!',
            'score.integer' => 'Bintang harus berupa bilangan bulat.',
            'score.between' => 'Pilih 1 sampai 5 bintang.',
            'comment.string' => 'Komentar harus berupa teks.',
            'comment.max' => 'Komentar maksimal 200 karakter.',
        ]);
        $saved = DB::transaction(function () use ($request, $trip, $input): Trip {
            // Kunci perjalanan yang sama agar dua permintaan tidak membuat rating ganda.
            $record = Trip::where('passenger_id', $request->user()->id)->lockForUpdate()->findOrFail($trip);
            abort_unless($record->status === 'completed', 409, 'Perjalanan belum selesai.');
            abort_if($record->rating()->exists(), 409, 'Perjalanan ini sudah kamu nilai.');
            $record->rating()->create(['score' => $input['score'], 'comment' => trim($input['comment'] ?? '')]);

            return $record->load(['driver', 'rating']);
        });

        return new TripResource($saved);
    }
}
