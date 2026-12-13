<?php

namespace Tests\Support;

use App\Services\Push\PushResult;
use App\Services\Push\PushSender;

class FakePushSender implements PushSender
{
    public array $sent = [];

    public function send(string $token, string $title, string $body, array $data): PushResult
    {
        $this->sent[] = compact('token', 'title', 'body', 'data');

        return PushResult::Sent;
    }
}
