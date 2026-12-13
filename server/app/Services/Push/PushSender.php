<?php

namespace App\Services\Push;

interface PushSender
{
    public function send(string $token, string $title, string $body, array $data): PushResult;
}
