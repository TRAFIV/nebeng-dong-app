<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Device;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/**
 * Mendaftarkan/melepas HP untuk notifikasi (kontrak bagian 2 dan 5).
 * Aplikasi memanggil POST setelah masuk dan saat token berganti,
 * DELETE sebelum keluar.
 */
class DeviceController extends Controller
{
    /** POST /api/v1/devices {fcm_token, platform?} → 204 */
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

        // Satu HP bisa berpindah akun: token selalu ikut akun yang terakhir masuk.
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

    /** DELETE /api/v1/devices {fcm_token} → 204, juga bila token tidak dikenal. */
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
