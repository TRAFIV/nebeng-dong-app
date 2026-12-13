<?php

namespace App\Console\Commands;

use App\Models\Booking;
use App\Services\PushNotifier;
use Illuminate\Console\Command;

/**
 * Mengirim notifikasi pengingat berangkat ke penumpang untuk pesanan diterima
 * yang akan cabut dalam 30 menit ke depan (Modul 2 — Taris).
 */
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

            // Klaim atomik supaya jadwal yang berjalan bersamaan tidak mengirim dua kali.
            $claimed = Booking::query()
                ->whereKey($booking->id)
                ->whereNull('reminded_at')
                ->update(['reminded_at' => $now]);

            if ($claimed === 0) {
                continue;
            }

            // Pesanan bisa saja baru diterima beberapa menit sebelum berangkat.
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
