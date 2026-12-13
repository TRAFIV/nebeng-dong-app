<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Device;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class DeviceController extends Controller
{
    public function store(Request $request): Response
    {
        $data = $request->validate([
            'fcm_token' => ['required', 'string', 'max:512'],
            'platform' => ['nullable', 'in:android,ios'],
        ], [
            'fcm_token.required' => 'Token notifikasi wajib dikirim.',
            'fcm_token.max' => 'Token notifikasi terlalu panjang.',
            'platform.in' => 'Platform harus android atau ios.',
        ]);

        Device::updateOrCreate(
            ['token' => $data['fcm_token']],
            [
                'user_id' => $request->user()->id,
                'platform' => $data['platform'] ?? 'android',
                'last_seen_at' => now(),
            ],
        );

        return response()->noContent();
    }

    public function destroy(Request $request): Response
    {
        $data = $request->validate(
            ['fcm_token' => ['required', 'string', 'max:512']],
            ['fcm_token.required' => 'Token notifikasi wajib dikirim.'],
        );

        Device::where('user_id', $request->user()->id)
            ->where('token', $data['fcm_token'])
            ->delete();

        return response()->noContent();
    }
}
