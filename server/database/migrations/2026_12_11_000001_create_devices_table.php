<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * HP penumpang yang boleh menerima notifikasi (token FCM).
 * Hanya token yang disimpan; isi notifikasi cukup jenis dan ID, data lengkap
 * tetap diambil aplikasi dari REST API (kontrak bagian 5).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('devices', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            // Token FCM bisa panjang; satu token hanya milik satu akun.
            $table->string('token', 512)->unique();
            $table->string('platform', 20)->default('android');
            $table->timestamp('last_seen_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('devices');
    }
};
