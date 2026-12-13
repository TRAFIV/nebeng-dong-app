<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    // Notifikasi FCM: path file kunci service account Firebase. Simpan di luar
    // Git, mis. storage/app/private/firebase.json. Kosong = notifikasi dilewati.
    'fcm' => [
        'credentials' => env('FCM_CREDENTIALS') ? base_path(env('FCM_CREDENTIALS')) : null,
    ],

    // Jalur jalan otomatis untuk form Rute admin (OSRM, sama dengan aplikasi).
    'routing' => [
        'url' => env('ROUTING_URL', 'https://routing.openstreetmap.de/routed-car'),
        'user_agent' => env('ROUTING_USER_AGENT', 'NebengDongServer/1.0 (+https://github.com/TRAFIV/nebeng-dong-app)'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
