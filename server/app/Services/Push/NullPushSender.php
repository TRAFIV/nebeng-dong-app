<?php

namespace App\Services\Push;

use Illuminate\Support\Facades\Log;

class NullPushSender implements PushSender
{
    public function send(string $token, string $title, string $body, array $data): PushResult
    {
        Log::info('Notifikasi dilewati (FCM belum dikonfigurasi).', ['title' => $title, 'data' => $data]);

        return PushResult::Skipped;
    }
}
