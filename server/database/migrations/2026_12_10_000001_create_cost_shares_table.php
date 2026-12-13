<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cost_shares', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('ride_id')->constrained()->cascadeOnDelete();
            $table->unsignedBigInteger('booking_id')->nullable();

            $table->string('driver_name');
            $table->string('origin');
            $table->string('destination');

            $table->date('trip_date');
            $table->string('trip_status', 20)->default('scheduled');
            $table->unsignedInteger('fare_per_person')->nullable();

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
