<?php

namespace App\Services;

use App\Models\Device;
use App\Models\User;
use App\Services\Push\PushResult;
use App\Services\Push\PushSender;

/**
 * Satu pintu notifikasi untuk semua modul.
 *
 * Contoh di aksi admin modulmu:
 *     app(PushNotifier::class)->send($booking->user, 'booking', $booking->id,
 *         'Pesananmu diterima!', 'Siap-siap di titik jemput ya.');
 *
 * Jenis yang disepakati (kontrak bagian 5): booking, cost_share, trip, summary.
 * Aplikasi membuka tab terkait lalu memuat ulang datanya dari REST API.
 */
class PushNotifier
{
    public const TYPES = ['booking', 'cost_share', 'trip', 'summary'];

    public function __construct(private readonly PushSender $sender) {}

    /** @return int jumlah HP yang berhasil dikirimi */
    public function send(User $user, string $type, int|string $id, string $title, string $body): int
    {
        if (! in_array($type, self::TYPES, true)) {
            throw new \InvalidArgumentException("Jenis notifikasi tidak dikenal: {$type}");
        }

        $sent = 0;
        foreach (Device::where('user_id', $user->id)->get() as $device) {
            $result = $this->sender->send($device->token, $title, $body, [
                'type' => $type,
                'id' => (string) $id,
            ]);
            if ($result === PushResult::Sent) {
                $sent++;
            } elseif ($result === PushResult::InvalidToken) {
                // Aplikasi sudah dihapus/diinstal ulang: token tidak dipakai lagi.
                $device->delete();
            }
        }

        return $sent;
    }
}
