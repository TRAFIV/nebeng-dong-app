<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Sambungkan Pesanan, Ongkos, dan Perjalanan dengan kunci asing. Menghapus satu
 * catatan di panel mengosongkan tautannya, tidak meninggalkan ID yang menggantung.
 */
return new class extends Migration
{
    public function up(): void
    {
        // booking_id dulu diisi bebas lewat form admin sebelum tabel pesanan ada.
        DB::table('cost_shares')
            ->whereNotNull('booking_id')
            ->whereNotIn('booking_id', DB::table('bookings')->select('id'))
            ->update(['booking_id' => null]);
        DB::table('bookings')
            ->whereNotNull('cost_share_id')
            ->whereNotIn('cost_share_id', DB::table('cost_shares')->select('id'))
            ->update(['cost_share_id' => null]);
        DB::table('bookings')
            ->whereNotNull('trip_id')
            ->whereNotIn('trip_id', DB::table('trips')->select('id'))
            ->update(['trip_id' => null]);

        Schema::table('cost_shares', function (Blueprint $table) {
            $table->foreign('booking_id')->references('id')->on('bookings')->nullOnDelete();
        });
        Schema::table('bookings', function (Blueprint $table) {
            $table->foreign('cost_share_id')->references('id')->on('cost_shares')->nullOnDelete();
            $table->foreign('trip_id')->references('id')->on('trips')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('bookings', function (Blueprint $table) {
            $table->dropForeign(['cost_share_id']);
            $table->dropForeign(['trip_id']);
        });
        Schema::table('cost_shares', function (Blueprint $table) {
            $table->dropForeign(['booking_id']);
        });
    }
};
