<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\CostShare;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Support\Facades\DB;

/**
 * Satu tombol "Tandai selesai" untuk admin (keputusan 15).
 *
 * Menyelesaikan ongkos, perjalanan (Modul 4), dan pesanannya (Modul 2)
 * sekaligus, supaya penumpang bisa membayar dan menilai pengemudi dari satu
 * kejadian. Perjalanan biasanya sudah dibuat saat pesanan diterima; untuk
 * ongkos yang dicatat manual tanpa pesanan, perjalanannya dibuat di sini.
 */
class CompleteCostShareTrip
{
    public function __construct(private readonly PushNotifier $push) {}

    /** @return bool true bila baru diselesaikan (dan penumpang dikabari). */
    public function handle(User $actor, CostShare $share): bool
    {
        abort_unless($actor->isAdmin(), 403, 'Hanya admin yang boleh menyelesaikan perjalanan.');
        abort_if($share->trip_date->isAfter(today()), 422, 'Tanggal perjalanan belum tiba.');

        $finished = DB::transaction(function () use ($share): bool {
            $record = CostShare::with('ride')->lockForUpdate()->findOrFail($share->id);
            $wasScheduled = $record->trip_status === CostShare::TRIP_SCHEDULED;
            $record->update(['trip_status' => CostShare::TRIP_COMPLETED]);

            // Satu perjalanan per penumpang/rute/tanggal (unik di tabel trips).
            $trip = Trip::where('passenger_id', $record->user_id)
                ->where('ride_id', $record->ride_id)
                ->whereDate('trip_date', $record->trip_date)
                ->lockForUpdate()
                ->first()
                ?? Trip::create([
                    'passenger_id' => $record->user_id,
                    'ride_id' => $record->ride_id,
                    'trip_date' => $record->trip_date,
                    'driver_id' => $record->ride->driver_id,
                    'origin' => $record->origin,
                    'destination' => $record->destination,
                    // trips.fare wajib angka; ongkos belum diatur dicatat 0.
                    'fare' => $record->fare_per_person ?? 0,
                    'status' => 'scheduled',
                ]);
            if ($trip->status !== 'completed') {
                $trip->update([
                    'status' => 'completed',
                    'completed_at' => now(),
                    // Ongkos bisa baru diatur admin setelah pesanan diterima.
                    'fare' => $record->fare_per_person ?? 0,
                ]);
            }
            if ($record->booking_id !== null) {
                Booking::whereKey($record->booking_id)->update([
                    'trip_status' => Booking::TRIP_COMPLETED,
                    'cost_share_id' => $record->id,
                    'trip_id' => $trip->id,
                ]);
            }

            return $wasScheduled;
        });

        if ($finished && $share->user !== null) {
            $fare = $share->fare_per_person;
            $this->push->send(
                $share->user,
                'cost_share',
                $share->id,
                'Perjalanan selesai 🎉',
                $fare === null
                    ? "Perjalanan bareng {$share->driver_name} selesai. Jangan lupa beri nilai, ya!"
                    : 'Ongkos Rp'.number_format($fare, 0, ',', '.')." ke {$share->driver_name} siap dibayar. Jangan lupa beri nilai, ya!",
            );
        }

        return $finished;
    }
}
