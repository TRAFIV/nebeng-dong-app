<?php

namespace App\Services\Push;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * FCM HTTP v1 dengan kunci service account Firebase.
 *
 * Firebase hanya mengantar notifikasi: isi data cukup jenis dan ID, data
 * aplikasi tetap di database server ini. Token akses Google dibuat dari JWT
 * bertanda tangan RS256 (ekstensi openssl bawaan PHP), disimpan di cache
 * ±55 menit.
 */
class FcmSender implements PushSender
{
    private const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

    /** @param  array{project_id: string, client_email: string, private_key: string, token_uri?: string}  $credentials */
    public function __construct(private readonly array $credentials) {}

    /** Membaca file service account; null bila tidak ada atau tidak lengkap. */
    public static function fromFile(?string $path): ?self
    {
        if ($path === null || $path === '' || ! is_file($path)) {
            return null;
        }
        $credentials = json_decode((string) file_get_contents($path), true);
        foreach (['project_id', 'client_email', 'private_key'] as $key) {
            if (! is_array($credentials) || empty($credentials[$key])) {
                Log::warning('File kunci FCM tidak lengkap.', ['path' => $path]);

                return null;
            }
        }

        return new self($credentials);
    }

    public function send(string $token, string $title, string $body, array $data): PushResult
    {
        try {
            $response = Http::withToken($this->accessToken())
                ->timeout(10)
                ->post("https://fcm.googleapis.com/v1/projects/{$this->credentials['project_id']}/messages:send", [
                    'message' => [
                        'token' => $token,
                        'notification' => ['title' => $title, 'body' => $body],
                        'data' => array_map('strval', $data),
                        'android' => ['priority' => 'high', 'notification' => ['channel_id' => 'nebeng_dong']],
                    ],
                ]);
        } catch (ConnectionException|RuntimeException $error) {
            Log::warning('Notifikasi gagal dikirim.', ['error' => $error->getMessage()]);

            return PushResult::Failed;
        }

        if ($response->successful()) {
            return PushResult::Sent;
        }
        $status = $response->json('error.status');
        $code = $response->json('error.details.0.errorCode');
        if ($response->status() === 404 || $status === 'NOT_FOUND' || $code === 'UNREGISTERED') {
            return PushResult::InvalidToken;
        }
        Log::warning('FCM menolak notifikasi.', ['status' => $response->status(), 'error' => $response->json('error.message')]);

        return PushResult::Failed;
    }

    private function accessToken(): string
    {
        return Cache::remember(
            'fcm_access_token_'.md5($this->credentials['client_email']),
            now()->addMinutes(55),
            function (): string {
                $response = Http::asForm()->timeout(10)->post(
                    $this->credentials['token_uri'] ?? 'https://oauth2.googleapis.com/token',
                    [
                        'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                        'assertion' => $this->signedJwt(),
                    ],
                );
                $token = $response->json('access_token');
                if (! $response->successful() || ! is_string($token)) {
                    throw new RuntimeException('Token akses Google tidak didapat.');
                }

                return $token;
            },
        );
    }

    private function signedJwt(): string
    {
        $now = time();
        $encode = fn (array $part) => rtrim(strtr(base64_encode(json_encode($part)), '+/', '-_'), '=');
        $unsigned = $encode(['alg' => 'RS256', 'typ' => 'JWT']).'.'.$encode([
            'iss' => $this->credentials['client_email'],
            'scope' => self::SCOPE,
            'aud' => $this->credentials['token_uri'] ?? 'https://oauth2.googleapis.com/token',
            'iat' => $now,
            'exp' => $now + 3600,
        ]);
        if (! openssl_sign($unsigned, $signature, $this->credentials['private_key'], OPENSSL_ALGO_SHA256)) {
            throw new RuntimeException('Kunci privat FCM tidak bisa dipakai.');
        }

        return $unsigned.'.'.rtrim(strtr(base64_encode($signature), '+/', '-_'), '=');
    }
}
