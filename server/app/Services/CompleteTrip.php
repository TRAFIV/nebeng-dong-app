<?php

namespace App\Services;

use App\Models\Trip;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class CompleteTrip
{
    public function handle(User $actor, Trip $trip): void
    {
        abort_unless($actor->isAdmin(), 403, 'Hanya admin yang boleh menyelesaikan perjalanan.');
        $completed = DB::transaction(function () use ($trip): ?Trip {
            $record = Trip::lockForUpdate()->findOrFail($trip->id);
            abort_if($record->trip_date->isFuture() && ! $record->trip_date->isToday(), 422, 'Tanggal perjalanan belum tiba.');
            if ($record->status === 'completed') {
                return null;
            }
            $record->update(['status' => 'completed', 'completed_at' => now()]);

            return $record;
        });

        // Kabari HP penumpang setelah transaksi tersimpan (fondasi notifikasi bersama).
        if ($completed?->passenger !== null) {
            app(PushNotifier::class)->send(
                $completed->passenger,
                'trip',
                $completed->id,
                'Perjalanan selesai 🎉',
                'Gimana perjalananmu? Yuk beri nilai pengemudinya.',
            );
        }
    }
}
