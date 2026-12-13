<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\CostShare;
use App\Models\Trip;
use Illuminate\Support\Facades\DB;

class BookingTripRecords
{
    public function open(Booking $booking): void
    {
        DB::transaction(function () use ($booking): void {
            $fare = $booking->fare_per_person > 0 ? $booking->fare_per_person : null;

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
