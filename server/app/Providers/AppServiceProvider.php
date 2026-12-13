<?php

namespace App\Providers;

use App\Services\Push\FcmSender;
use App\Services\Push\NullPushSender;
use App\Services\Push\PushSender;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(PushSender::class, fn () => FcmSender::fromFile(
            config('services.fcm.credentials'),
        ) ?? new NullPushSender);
    }

    public function boot(): void {}
}
