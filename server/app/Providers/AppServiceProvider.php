<?php

namespace App\Providers;

use App\Services\Push\FcmSender;
use App\Services\Push\NullPushSender;
use App\Services\Push\PushSender;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        // Notifikasi lewat FCM bila kunci Firebase dipasang (FCM_CREDENTIALS),
        // selain itu dilewati dan dicatat di log.
        $this->app->singleton(PushSender::class, fn () => FcmSender::fromFile(
            config('services.fcm.credentials'),
        ) ?? new NullPushSender);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        //
    }
}
