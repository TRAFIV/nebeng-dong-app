<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Tebengan bisa rutin (hari di `schedule_days`) atau sekali jalan pada satu
 * tanggal (`run_date`). Rute yang sudah ada tetap rutin.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('rides', function (Blueprint $table) {
            $table->date('run_date')->nullable()->after('schedule_days');
        });
    }

    public function down(): void
    {
        Schema::table('rides', function (Blueprint $table) {
            $table->dropColumn('run_date');
        });
    }
};
