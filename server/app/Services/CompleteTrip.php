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
        DB::transaction(function () use ($trip): void {
            $record = Trip::lockForUpdate()->findOrFail($trip->id);
            abort_if($record->trip_date->isFuture() && ! $record->trip_date->isToday(), 422, 'Tanggal perjalanan belum tiba.');
            if ($record->status === 'completed') {
                return;
            }
            $record->update(['status' => 'completed', 'completed_at' => now()]);
        });
    }
}
