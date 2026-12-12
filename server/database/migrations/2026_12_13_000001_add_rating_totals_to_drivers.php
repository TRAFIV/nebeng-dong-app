<?php

use App\Models\Driver;
use App\Models\Trip;
use App\Models\TripRating;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Jumlah dan banyaknya penilaian disimpan utuh, karena kolom `rating` hanya
 * satu angka di belakang koma: merata-ratakan dari sana membuat angkanya macet.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('drivers', function (Blueprint $table) {
            $table->decimal('rating_total', 10, 1)->default(0)->after('rating');
            $table->unsignedInteger('rating_count')->default(0)->after('rating_total');
        });

        // Penilaian dan perjalanan yang sudah ada belum pernah dihitung.
        TripRating::with('trip')->orderBy('id')->get()
            ->each(fn (TripRating $rating) => Driver::find($rating->trip?->driver_id)?->addRating($rating->score));
        Trip::where('status', 'completed')->get()
            ->unique(fn (Trip $trip) => $trip->ride_id.'|'.$trip->trip_date->toDateString())
            ->each(fn (Trip $trip) => Driver::whereKey($trip->driver_id)->increment('trip_count'));
    }

    public function down(): void
    {
        Schema::table('drivers', function (Blueprint $table) {
            $table->dropColumn(['rating_total', 'rating_count']);
        });
    }
};
