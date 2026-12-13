<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Kendaraan dipilih per tebengan, karena satu pengemudi bisa naik mobil hari
 * ini dan motor besok. `drivers.vehicle_type` jadi kendaraan yang biasa dipakai.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('rides', function (Blueprint $table) {
            $table->string('vehicle_type', 10)->default('car')->after('driver_id');
        });

        // Rute lama memakai kendaraan pengemudinya; motor hanya satu penumpang.
        DB::table('rides')
            ->whereIn('driver_id', DB::table('drivers')->where('vehicle_type', 'motor')->pluck('id'))
            ->update(['vehicle_type' => 'motor', 'seat_capacity' => 1]);
    }

    public function down(): void
    {
        Schema::table('rides', function (Blueprint $table) {
            $table->dropColumn('vehicle_type');
        });
    }
};
