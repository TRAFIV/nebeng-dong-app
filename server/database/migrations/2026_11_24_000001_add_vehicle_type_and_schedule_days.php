<?php

use App\Support\Schedule;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('drivers', function (Blueprint $table) {
            $table->string('vehicle_type', 10)->default('car')->after('phone');
        });

        Schema::table('rides', function (Blueprint $table) {
            $table->json('schedule_days')->nullable()->after('schedule');
        });

        foreach (DB::table('rides')->select('id', 'schedule')->get() as $ride) {
            $days = Schedule::parse((string) $ride->schedule);
            DB::table('rides')->where('id', $ride->id)->update([
                'schedule_days' => $days === null ? null : json_encode($days),
            ]);
        }
    }

    public function down(): void
    {
        Schema::table('rides', function (Blueprint $table) {
            $table->dropColumn('schedule_days');
        });
        Schema::table('drivers', function (Blueprint $table) {
            $table->dropColumn('vehicle_type');
        });
    }
};
