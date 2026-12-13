<?php

namespace Tests\Feature;

use App\Models\Device;
use App\Models\User;
use App\Services\Push\FcmSender;
use App\Services\Push\NullPushSender;
use App\Services\Push\PushResult;
use App\Services\Push\PushSender;
use App\Services\PushNotifier;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use InvalidArgumentException;
use Tests\TestCase;

/** Pintu notifikasi bersama dan pengirim FCM HTTP v1. */
class PushNotifierTest extends TestCase
{
    use RefreshDatabase;

    public function test_sends_type_and_id_to_every_phone_and_drops_dead_tokens(): void
    {
        $sender = new class implements PushSender
        {
            /** @var list<array{string, string, array<string, string>}> */
            public array $sent = [];

            public function send(string $token, string $title, string $body, array $data): PushResult
            {
                $this->sent[] = [$token, $title, $data];

                return $token === 'hp-lama' ? PushResult::InvalidToken : PushResult::Sent;
            }
        };
        $user = User::factory()->create();
        Device::create(['user_id' => $user->id, 'token' => 'hp-baru']);
        Device::create(['user_id' => $user->id, 'token' => 'hp-lama']);
        Device::create(['user_id' => User::factory()->create()->id, 'token' => 'hp-orang-lain']);

        $sent = (new PushNotifier($sender))->send($user, 'booking', 12, 'Pesananmu diterima!', 'Siap-siap ya.');

        $this->assertSame(1, $sent);
        $this->assertCount(2, $sender->sent);
        $this->assertSame(['type' => 'booking', 'id' => '12'], $sender->sent[0][2]);
        $this->assertSame(['hp-baru', 'hp-orang-lain'], Device::orderBy('token')->pluck('token')->all());
    }

    public function test_unknown_type_is_rejected(): void
    {
        $this->expectException(InvalidArgumentException::class);
        (new PushNotifier(new NullPushSender))->send(User::factory()->create(), 'promo', 1, 'x', 'y');
    }

    public function test_without_credentials_notifications_are_skipped(): void
    {
        config(['services.fcm.credentials' => null]);
        $this->assertInstanceOf(NullPushSender::class, app(PushSender::class));
        $this->assertNull(FcmSender::fromFile(base_path('tidak-ada.json')));
    }

    public function test_fcm_sender_signs_in_to_google_and_reports_dead_tokens(): void
    {
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
        openssl_pkey_export($key, $privateKey);
        $sender = new FcmSender([
            'project_id' => 'nebeng-dong-test',
            'client_email' => 'push@nebeng-dong-test.iam.gserviceaccount.com',
            'private_key' => $privateKey,
        ]);
        Http::fake([
            'oauth2.googleapis.com/*' => Http::response(['access_token' => 'akses-123', 'expires_in' => 3600]),
            'fcm.googleapis.com/*/messages:send' => Http::sequence()
                ->push(['name' => 'projects/x/messages/1'])
                ->push(['error' => ['status' => 'NOT_FOUND', 'details' => [['errorCode' => 'UNREGISTERED']]]], 404),
        ]);

        $this->assertSame(PushResult::Sent, $sender->send('hp-1', 'Judul', 'Isi', ['type' => 'trip', 'id' => '3']));
        $this->assertSame(PushResult::InvalidToken, $sender->send('hp-2', 'Judul', 'Isi', ['type' => 'trip', 'id' => '3']));

        Http::assertSent(fn ($request) => str_contains($request->url(), 'oauth2.googleapis.com')
            && count(explode('.', $request['assertion'])) === 3);
        Http::assertSent(fn ($request) => str_contains($request->url(), 'projects/nebeng-dong-test/messages:send')
            && $request->hasHeader('Authorization', 'Bearer akses-123')
            && $request['message']['data'] === ['type' => 'trip', 'id' => '3']);
    }
}
