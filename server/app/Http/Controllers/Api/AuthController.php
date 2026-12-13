<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Daftar dan login token untuk aplikasi mobile (FR-17). Dipakai semua modul.
 *
 * Pendaftaran baru memeriksa domain email mahasiswa; kepemilikan emailnya
 * belum dibuktikan (belum ada kode verifikasi lewat email).
 */
class AuthController extends Controller
{
    /** POST /api/v1/auth/register → 201 {data: {token, user}}, langsung masuk. */
    public function register(Request $request): JsonResponse
    {
        if (is_string($request->input('email'))) {
            $request->merge(['email' => Str::lower(trim($request->input('email')))]);
        }

        $taken = 'Email ini sudah terdaftar. Masuk saja, ya.';
        $data = $request->validate([
            'name' => ['required', 'string', 'min:3', 'max:100'],
            'email' => ['required', 'string', 'email', 'max:255', 'ends_with:@'.User::STUDENT_EMAIL_DOMAIN, 'unique:users,email'],
            // Bcrypt hanya membaca 72 byte pertama.
            'password' => ['required', 'string', 'min:8', 'max:72'],
        ], [
            'name.required' => 'Nama wajib diisi.',
            'name.min' => 'Nama minimal 3 karakter.',
            'name.max' => 'Nama maksimal 100 karakter.',
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'email.ends_with' => 'Daftarnya pakai email mahasiswa (@'.User::STUDENT_EMAIL_DOMAIN.'), ya.',
            'email.unique' => $taken,
            'password.required' => 'Kata sandi wajib diisi.',
            'password.min' => 'Kata sandi minimal 8 karakter.',
            'password.max' => 'Kata sandi maksimal 72 karakter.',
        ]);

        try {
            // Selalu penumpang, apa pun yang dikirim; admin dibuat di server.
            $user = User::create([
                'name' => Str::squish($data['name']),
                'email' => $data['email'],
                'password' => $data['password'],
                'role' => User::ROLE_PASSENGER,
            ]);
        } catch (UniqueConstraintViolationException) {
            // Dua pendaftaran email yang sama di saat bersamaan.
            throw ValidationException::withMessages(['email' => $taken]);
        }

        return $this->session($user)->setStatusCode(201);
    }

    /** POST /api/v1/auth/login → {data: {token, user}} */
    public function login(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ], [
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'password.required' => 'Kata sandi wajib diisi.',
        ]);

        $user = User::where('email', $credentials['email'])->first();
        if ($user === null || ! Hash::check($credentials['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => 'Email atau kata sandi salah.',
            ]);
        }

        return $this->session($user);
    }

    /** POST /api/v1/auth/logout — mencabut token yang sedang dipakai. */
    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    /** GET /api/v1/me */
    public function me(Request $request): UserResource
    {
        return new UserResource($request->user());
    }

    /** Token baru beserta profilnya; dipakai masuk dan daftar. */
    private function session(User $user): JsonResponse
    {
        return response()->json([
            'data' => [
                'token' => $user->createToken('mobile')->plainTextToken,
                'user' => new UserResource($user),
            ],
        ]);
    }
}
