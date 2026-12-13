<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\CostShare;
use App\Models\Trip;
use Illuminate\Support\Facades\DB;

/**
 * Menyambungkan Pesanan (Modul 2) dengan Ongkos (Modul 3) dan Perjalanan
 * (Modul 4): satu pesanan diterima = satu perjalanan = satu ongkos
 * (keputusan 15).
 *
 * Dipanggil dari [Booking::accept] dan [Booking::cancel] di dalam transaksi
 * yang sama, sehingga ketiganya tidak pernah tersimpan setengah jalan.
 */
class BookingTripRecords
{
    /** Pesanan diterima: siapkan perjalanan dan ongkosnya. */
    public function open(Booking $booking): void
    {
        DB::transaction(function () use ($booking): void {
            // 0 di rute berarti "belum diatur", di ongkos ditulis null.
            $fare = $booking->fare_per_person > 0 ? $booking->fare_per_person : null;

            // Catatan yang terlanjur dibuat manual oleh admin dipakai ulang.
            $share = CostShare::where('user_id', $booking->user_id)
                ->where('ride_id', $booking->ride_id)
                ->whereDate('trip_date', $booking->trip_date)
                ->where('trip_status', CostShare::TRIP_SCHEDULED)
                ->whereNull('booking_id')
                ->first()
                ?? new CostShare([
                    'user_id' => $booking->user_id,
                    'ride_id' => $booking->ride_id,
                    'driver_name' => $booking->driver_name,
                    'origin' => $booking->origin,
                    'destination' => $booking->destination,
                    'trip_date' => $booking->trip_date,
                    'trip_status' => CostShare::TRIP_SCHEDULED,
                    'fare_per_person' => $fare,
                ]);
            $share->booking_id = $booking->id;
            $share->save();

            $trip = Trip::where('passenger_id', $booking->user_id)
                ->where('ride_id', $booking->ride_id)
                ->whereDate('trip_date', $booking->trip_date)
                ->first()
                ?? Trip::create([
                    'passenger_id' => $booking->user_id,
                    'ride_id' => $booking->ride_id,
                    'driver_id' => $booking->ride->driver_id,
                    'trip_date' => $booking->trip_date,
                    'origin' => $booking->origin,
                    'destination' => $booking->destination,
                    'fare' => $fare ?? 0,
                    'status' => 'scheduled',
                ]);

            $booking->update(['cost_share_id' => $share->id, 'trip_id' => $trip->id]);
            $this->syncPassengerCount($booking);
        });
    }

    /** Pesanan diterima lalu dibatalkan: hapus catatan yang belum berjalan. */
    public function close(Booking $booking): void
    {
        DB::transaction(function () use ($booking): void {
            CostShare::whereKey($booking->cost_share_id)
                ->where('trip_status', CostShare::TRIP_SCHEDULED)
                ->delete();
            Trip::whereKey($booking->trip_id)->where('status', 'scheduled')->delete();
            $booking->update(['cost_share_id' => null, 'trip_id' => null]);
            $this->syncPassengerCount($booking);
        });
    }

    /** Jumlah penumpang serombongan ikut berubah saat ada yang diterima/batal. */
    private function syncPassengerCount(Booking $booking): void
    {
        $passengers = (int) Booking::where('ride_id', $booking->ride_id)
            ->whereDate('trip_date', $booking->trip_date)
            ->where('status', Booking::STATUS_ACCEPTED)
            ->sum('seats');

        CostShare::where('ride_id', $booking->ride_id)
            ->whereDate('trip_date', $booking->trip_date)
            ->where('trip_status', CostShare::TRIP_SCHEDULED)
            ->whereNotNull('booking_id')
            ->update(['passenger_count' => $passengers]);
    }
}
