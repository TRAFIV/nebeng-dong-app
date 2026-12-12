<?php

namespace App\Filament\Widgets;

use App\Filament\Resources\Bookings\BookingResource;
use App\Filament\Resources\CostShares\CostShareResource;
use App\Filament\Resources\Rides\RideResource;
use App\Models\Booking;
use App\Models\CostShare;
use App\Models\Ride;
use Filament\Widgets\Widget;

/**
 * Daftar "Perlu ditindak" di Beranda: hanya hal yang menunggu admin, masing-
 * masing dengan tautan ke daftar yang sudah tersaring.
 */
class ActionQueueWidget extends Widget
{
    protected string $view = 'filament.admin.widgets.action-queue';

    protected int|string|array $columnSpan = 'full';

    protected static ?int $sort = 1;

    // Langsung tampil, tanpa kerangka loading: datanya kecil.
    protected static bool $isLazy = false;

    /**
     * @return list<array{icon: string, title: string, hint: string, action: string, url: string}>
     */
    public function items(): array
    {
        $items = [];

        $waiting = Booking::where('status', Booking::STATUS_WAITING)->count();
        if ($waiting > 0) {
            $items[] = [
                'icon' => '🙋',
                'title' => "{$waiting} pesanan menunggu jawaban",
                'hint' => 'Penumpang menunggu kabar. Tanyakan ke pengemudi, lalu terima atau tolak.',
                'action' => 'Jawab pesanan',
                'url' => BookingResource::getUrl('index', ['activeTab' => 'menunggu']),
            ];
        }

        $awaiting = CostShare::where('payment_status', CostShare::PAYMENT_AWAITING_CONFIRMATION)->count();
        if ($awaiting > 0) {
            $items[] = [
                'icon' => '💳',
                'title' => "{$awaiting} pembayaran menunggu konfirmasi",
                'hint' => 'Penumpang sudah menekan "Sudah Bayar". Cek ke pengemudi, lalu konfirmasi.',
                'action' => 'Konfirmasi',
                'url' => CostShareResource::getUrl('index', ['activeTab' => 'menunggu']),
            ];
        }

        $unfinished = CostShare::where('trip_status', CostShare::TRIP_SCHEDULED)
            ->whereDate('trip_date', '<', today())
            ->count();
        if ($unfinished > 0) {
            $items[] = [
                'icon' => '🏁',
                'title' => "{$unfinished} perjalanan belum ditandai selesai",
                'hint' => 'Tanggalnya sudah lewat. Penumpang baru bisa bayar setelah perjalanan selesai.',
                'action' => 'Tandai selesai',
                'url' => CostShareResource::getUrl('index', ['activeTab' => 'belum-selesai']),
            ];
        }

        $full = count(Ride::fullOnNextRunIds());
        if ($full > 0) {
            $items[] = [
                'icon' => '💺',
                'title' => "{$full} rute kursinya habis",
                'hint' => 'Untuk tanggal jalan terdekat, jadi tidak muncul di pencarian tanggal itu.',
                'action' => 'Lihat rute',
                'url' => RideResource::getUrl('index', ['activeTab' => 'penuh']),
            ];
        }

        $noFare = Ride::where('is_active', true)->where('fare_per_person', 0)->count();
        if ($noFare > 0) {
            $items[] = [
                'icon' => '🏷️',
                'title' => "{$noFare} rute belum ada ongkosnya",
                'hint' => 'Penumpang melihat "Ongkos belum diatur" di aplikasi.',
                'action' => 'Atur ongkos',
                'url' => RideResource::getUrl('index', ['activeTab' => 'tanpa-ongkos']),
            ];
        }

        return $items;
    }
}
