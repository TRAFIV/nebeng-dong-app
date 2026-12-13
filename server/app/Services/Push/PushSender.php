<?php

namespace App\Services\Push;

/** Pengantar satu notifikasi ke satu HP. */
interface PushSender
{
    /**
     * @param  array<string, string>  $data  isi data (jenis dan ID saja)
     */
    public function send(string $token, string $title, string $body, array $data): PushResult;
}
