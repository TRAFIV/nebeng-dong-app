<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    private function passenger(): User
    {
        return User::factory()->create([
            'email' => 'mikail@student.unand.ac.id',
            'password' => 'rahasia123',
        ]);
    }

    public function test_login_returns_a_token_that_opens_me(): void
    {
        $this->passenger();

        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'mikail@student.unand.ac.id',
            'password' => 'rahasia123',
        ]);

        $login->assertOk()
            ->assertJsonPath('data.user.email', 'mikail@student.unand.ac.id')
            ->assertJsonPath('data.user.role', User::ROLE_PASSENGER)
            ->assertJsonMissingPath('data.user.password');
        $token = $login->json('data.token');

        $this->withToken($token)->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.email', 'mikail@student.unand.ac.id');
    }

    public function test_wrong_password_uses_the_contract_error_format(): void
    {
        $this->passenger();

        $this->postJson('/api/v1/auth/login', [
            'email' => 'mikail@student.unand.ac.id',
            'password' => 'salah',
        ])
            ->assertStatus(422)
            ->assertExactJson([
                'message' => 'Email atau kata sandi salah.',
                'errors' => ['email' => ['Email atau kata sandi salah.']],
            ]);

        $this->postJson('/api/v1/auth/login', [])
            ->assertStatus(422)
            ->assertJsonPath('errors.email.0', 'Email wajib diisi.')
            ->assertJsonPath('errors.password.0', 'Kata sandi wajib diisi.');
    }

    private function register(array $changes = []): TestResponse
    {
        return $this->postJson('/api/v1/auth/register', array_merge([
            'name' => 'Siti Rahma',
            'email' => 'siti@student.unand.ac.id',
            'password' => 'rahasia123',
        ], $changes));
    }

    public function test_student_registers_and_is_signed_in_right_away(): void
    {
        $response = $this->register(['name' => '  Siti   Rahma ', 'email' => ' Siti@Student.Unand.ac.id ', 'role' => User::ROLE_ADMIN])
            ->assertCreated()
            ->assertJsonPath('data.user.name', 'Siti Rahma')
            ->assertJsonPath('data.user.email', 'siti@student.unand.ac.id')
            // Peran dari permintaan diabaikan.
            ->assertJsonPath('data.user.role', User::ROLE_PASSENGER)
            ->assertJsonMissingPath('data.user.password');

        $this->withToken($response->json('data.token'))->getJson('/api/v1/me')
            ->assertOk()->assertJsonPath('data.name', 'Siti Rahma');
        $this->postJson('/api/v1/auth/login', ['email' => 'siti@student.unand.ac.id', 'password' => 'rahasia123'])
            ->assertOk();
        $this->assertNotSame('rahasia123', User::firstWhere('email', 'siti@student.unand.ac.id')->password);
    }

    public function test_registration_only_accepts_new_student_emails(): void
    {
        $onlyStudent = 'Daftarnya pakai email mahasiswa (@student.unand.ac.id), ya.';
        foreach (['siti@gmail.com', 'siti@unand.ac.id', 'siti@student.unand.ac.id.evil.com', 'siti@xstudent.unand.ac.id'] as $email) {
            $this->register(['email' => $email])->assertUnprocessable()->assertJsonPath('errors.email.0', $onlyStudent);
        }
        $this->register(['email' => ['siti']])->assertUnprocessable();
        $this->register(['name' => 'Si', 'password' => 'pendek'])->assertUnprocessable()
            ->assertJsonPath('errors.name.0', 'Nama minimal 3 karakter.')
            ->assertJsonPath('errors.password.0', 'Kata sandi minimal 8 karakter.');
        $this->assertSame(0, User::count());

        $this->register()->assertCreated();
        $this->register(['email' => 'SITI@student.unand.ac.id'])->assertUnprocessable()
            ->assertJsonPath('message', 'Email ini sudah terdaftar. Masuk saja, ya.');
        $this->assertSame(1, User::count());
    }

    public function test_registration_is_rate_limited(): void
    {
        for ($i = 0; $i < 30; $i++) {
            $this->register(['email' => 'bukan-kampus@gmail.com'])->assertUnprocessable();
        }
        $this->register()->assertStatus(429)
            ->assertExactJson(['message' => 'Terlalu banyak percobaan. Tunggu semenit, lalu coba lagi.']);
    }

    public function test_protected_routes_answer_401_and_404_in_indonesian(): void
    {
        $this->getJson('/api/v1/me')
            ->assertStatus(401)
            ->assertExactJson(['message' => 'Sesi kamu berakhir. Silakan masuk lagi.']);

        // Klien yang tidak mengirim header Accept JSON tetap dijawab 401, bukan dialihkan.
        $this->get('/api/v1/me')
            ->assertStatus(401)
            ->assertExactJson(['message' => 'Sesi kamu berakhir. Silakan masuk lagi.']);

        $this->getJson('/api/v1/tidak-ada')
            ->assertStatus(404)
            ->assertExactJson(['message' => 'Data tidak ditemukan.']);
    }

    public function test_logout_revokes_the_token(): void
    {
        $user = $this->passenger();
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)->postJson('/api/v1/auth/logout')->assertNoContent();

        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_login_is_rate_limited_and_public_pages_open(): void
    {
        for ($i = 0; $i < 30; $i++) {
            $this->postJson('/api/v1/auth/login', ['email' => 'x@student.unand.ac.id', 'password' => 'salah'])->assertUnprocessable();
        }
        $this->postJson('/api/v1/auth/login', ['email' => 'x@student.unand.ac.id', 'password' => 'salah'])->assertStatus(429);

        $this->get('/')->assertOk()->assertSee('/privasi');
        config(['app.contact_email' => 'halo@contoh.id']);
        $this->get('/privasi')->assertOk()->assertSee('halo@contoh.id');
    }
}
