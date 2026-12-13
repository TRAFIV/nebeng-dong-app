<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('rides', function (Blueprint $table) {
            $table->id();
            $table->foreignId('driver_id')->constrained()->cascadeOnDelete();

            $table->string('origin_label');
            $table->string('origin_address')->nullable();
            $table->decimal('origin_lat', 10, 7);
            $table->decimal('origin_lng', 10, 7);
            $table->string('destination_label');
            $table->string('destination_address')->nullable();
            $table->decimal('destination_lat', 10, 7);
            $table->decimal('destination_lng', 10, 7);

            $table->string('schedule', 50);
            $table->string('departure_time', 5);
            $table->unsignedTinyInteger('seat_capacity');
            $table->unsignedTinyInteger('seats_available');
            $table->unsignedInteger('fare_per_person')->default(0);

            $table->json('route_coordinates');
            $table->unsignedInteger('route_distance_m');
            $table->unsignedInteger('route_duration_s');

            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('rides');
    }
};
