<?php

namespace App\Console\Commands;

use App\Models\Booking;
use App\Services\PushNotifier;
use Illuminate\Console\Command;

class RemindBookingsCommand extends Command
{
    protected $signature = 'bookings:remind';

    protected $description = 'Kirim notifikasi pengingat untuk pesanan diterima yang cabut dalam 30 menit ke depan';

    public function handle(PushNotifier $notifier): int
    {
        $now = now();
        $windowEnd = $now->copy()->addMinutes(30);

        $candidates = Booking::query()
            ->with('user')
            ->where('status', Booking::STATUS_ACCEPTED)
            ->where('trip_status', Booking::TRIP_SCHEDULED)
            ->whereNull('reminded_at')
            ->whereDate('trip_date', '>=', $now->toDateString())
            ->whereDate('trip_date', '<=', $windowEnd->toDateString())
            ->get();

        $reminded = 0;

        foreach ($candidates as $booking) {
            $departureAt = $booking->departureAt();
            if ($departureAt->lte($now) || $departureAt->gt($windowEnd)) {
                continue;
            }

            $claimed = Booking::query()
                ->whereKey($booking->id)
                ->whereNull('reminded_at')
                ->update(['reminded_at' => $now]);

            if ($claimed === 0) {
                continue;
            }

            $minutes = max(1, (int) ceil($now->diffInSeconds($departureAt) / 60));
            if ($booking->user !== null) {
                $notifier->send(
                    $booking->user,
                    'booking',
                    $booking->id,
                    "Tebenganmu cabut {$minutes} menit lagi",
                    "Bareng {$booking->driver_name} dari {$booking->pickup_location}.",
                );
            }

            $reminded++;
        }

        $this->info("Pengingat dikirim untuk {$reminded} pesanan.");

        return self::SUCCESS;
    }
}
