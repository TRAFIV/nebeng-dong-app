<?php

namespace App\Services;

use App\Models\Device;
use App\Models\User;
use App\Services\Push\PushResult;
use App\Services\Push\PushSender;

class PushNotifier
{
    public const TYPES = ['booking', 'cost_share', 'trip', 'summary'];

    public function __construct(private readonly PushSender $sender) {}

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
                $device->delete();
            }
        }

        return $sent;
    }
}
