<?php

namespace Tests\Support;

use App\Services\Push\PushResult;
use App\Services\Push\PushSender;

/** Mencatat notifikasi yang dikirim tanpa menghubungi FCM. */
class FakePushSender implements PushSender
{
    /** @var list<array{token: string, title: string, body: string, data: array<string, string>}> */
    public array $sent = [];

    public function send(string $token, string $title, string $body, array $data): PushResult
    {
        $this->sent[] = compact('token', 'title', 'body', 'data');

        return PushResult::Sent;
    }
}
