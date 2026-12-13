<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Jumlah penumpang perjalanan (Modul 3, Shiddiq). Migrasi terpisah karena
 * tabel cost_shares sudah dibuat di VPS; null = belum diatur admin.
 * Dipakai menghitung "Total ongkos" = fare_per_person × passenger_count.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('cost_shares', function (Blueprint $table) {
            $table->unsignedTinyInteger('passenger_count')->nullable()->after('fare_per_person');
        });
    }

    public function down(): void
    {
        Schema::table('cost_shares', function (Blueprint $table) {
            $table->dropColumn('passenger_count');
        });
    }
};
