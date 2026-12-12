<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Pesanan tebengan milik penumpang per rute dan tanggal berangkat (Modul 2).
 * Bentuk JSON-nya: docs/api/kontrak-api.md bagian 4.2.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('bookings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('ride_id')->constrained()->cascadeOnDelete();
            // Kunci silang modul (Ongkos & Rating); nullable tanpa FK sampai disambungkan.
            $table->unsignedBigInteger('cost_share_id')->nullable();
            $table->unsignedBigInteger('trip_id')->nullable();

            $table->date('trip_date');
            $table->unsignedTinyInteger('seats')->default(1);
            $table->string('pickup_location');
            $table->decimal('pickup_lat', 10, 7)->nullable();
            $table->decimal('pickup_lng', 10, 7)->nullable();
            $table->string('note', 200)->nullable();

            // waiting | accepted | rejected | cancelled.
            $table->string('status', 20)->default('waiting');
            // scheduled | completed.
            $table->string('trip_status', 20)->default('scheduled');

            // Salinan data rute & pengemudi saat pesanan dibuat agar riwayat tetap utuh.
            $table->string('driver_name');
            $table->decimal('driver_rating', 2, 1)->default(5.0);
            $table->unsignedInteger('driver_trip_count')->default(0);
            $table->string('vehicle_type', 10)->default('car');
            $table->string('origin');
            $table->string('destination');
            $table->string('departure_time', 5);
            $table->unsignedInteger('fare_per_person')->default(0);

            $table->timestamp('decided_at')->nullable();
            $table->timestamp('cancelled_at')->nullable();
            $table->timestamps();

            $table->index(['ride_id', 'trip_date', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('bookings');
    }
};
