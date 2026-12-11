<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\PersonalAccessToken;

class DeviceController extends Controller
{
    public function store(Request $request): Response
    {
        abort_unless($request->user()->role === User::ROLE_PASSENGER, 403, 'Hanya untuk penumpang.');
        $input = $request->validate(['fcm_token' => ['required', 'string', 'max:4096']], [
            'fcm_token.required' => 'Token perangkat wajib diisi.',
            'fcm_token.string' => 'Token perangkat harus berupa teks.',
            'fcm_token.max' => 'Token perangkat terlalu panjang.',
        ]);
        $token = trim($input['fcm_token']);
        abort_if($token === '', 422, 'Token perangkat wajib diisi.');
        $session = $request->user()->currentAccessToken();
        abort_unless($session instanceof PersonalAccessToken, 401, 'Masuk lewat aplikasi untuk mendaftarkan perangkat.');
        DB::table('passenger_devices')->upsert([[
            'user_id' => $request->user()->id,
            'access_token_id' => $session->id,
            'fcm_token' => $token,
            'token_hash' => hash('sha256', $token),
            'created_at' => now(), 'updated_at' => now(),
        ]], ['token_hash'], ['user_id', 'access_token_id', 'fcm_token', 'updated_at']);

        return response()->noContent();
    }
}
