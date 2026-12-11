<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Ongkos satu penumpang untuk satu perjalanan (Modul 3).
 * Bentuk JSON-nya: docs/api/kontrak-api.md bagian 4.1.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cost_shares', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('ride_id')->constrained()->cascadeOnDelete();
            // Kunci pesanan Modul 2; tabelnya belum ada, jadi belum FK.
            // Null sampai pembuatan pesanan bisa memicu baris ini otomatis.
            $table->unsignedBigInteger('booking_id')->nullable();

            // Salinan saat baris dibuat; tidak ikut berubah bila rute diedit.
            $table->string('driver_name');
            $table->string('origin');
            $table->string('destination');

            $table->date('trip_date');
            // scheduled | completed.
            $table->string('trip_status', 20)->default('scheduled');
            // Null berarti ongkos belum diatur, bukan gratis.
            $table->unsignedInteger('fare_per_person')->nullable();
            // Jumlah penumpang perjalanan ini; null = belum diatur admin.
            // Dipakai untuk menghitung "Total ongkos" = fare_per_person × ini.
            $table->unsignedTinyInteger('passenger_count')->nullable();

            // unreported | awaiting_confirmation | confirmed.
            $table->string('payment_status', 24)->default('unreported');
            $table->timestamp('declared_at')->nullable();
            $table->timestamp('confirmed_at')->nullable();

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('cost_shares');
    }
};
