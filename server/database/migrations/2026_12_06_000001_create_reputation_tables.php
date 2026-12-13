<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('trips', function (Blueprint $table) {
            $table->id();
            $table->foreignId('passenger_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('ride_id')->constrained()->restrictOnDelete();
            $table->foreignId('driver_id')->constrained()->restrictOnDelete();
            $table->date('trip_date');
            $table->string('origin');
            $table->string('destination');
            $table->unsignedInteger('fare');
            $table->string('status')->default('scheduled');
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();
            $table->unique(['passenger_id', 'ride_id', 'trip_date']);
        });
        Schema::create('trip_ratings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('trip_id')->unique()->constrained()->cascadeOnDelete();
            $table->unsignedTinyInteger('score');
            $table->string('comment', 200)->default('');
            $table->timestamps();
        });
        // Token HP memakai tabel `devices` bersama (fondasi notifikasi).
    }

    public function down(): void
    {
        Schema::dropIfExists('trip_ratings');
        Schema::dropIfExists('trips');
    }
};
