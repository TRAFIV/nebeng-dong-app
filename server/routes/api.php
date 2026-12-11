<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\CostShareController;
use App\Http\Controllers\Api\DeviceController;
use App\Http\Controllers\Api\RideController;
use Illuminate\Support\Facades\Route;

/*
| REST API Nebeng Dong — semua alamat diawali /api/v1.
| Kontrak lengkap: docs/api/kontrak-api.md (di root repo).
|
| Cara menambah endpoint modul: lihat server/README.md bagian
| "Menambah endpoint modulmu", dan contoh RideController.
*/

Route::prefix('v1')->group(function () {
    // Akun (dasar; dilanjutkan pemilik modul Akun)
    Route::post('auth/login', [AuthController::class, 'login']);

    // Rute — Modul 1 (Mikail). Data publik, boleh dibaca sebelum masuk.
    Route::get('rides', [RideController::class, 'index']);

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::get('me', [AuthController::class, 'me']);

        // Notifikasi: daftarkan/lepas token FCM HP penumpang.
        Route::post('devices', [DeviceController::class, 'store']);
        Route::delete('devices', [DeviceController::class, 'destroy']);

        // Pesanan — Modul 2 (Taris)
        Route::get('bookings', [BookingController::class, 'index']);
        Route::get('bookings/{booking}', [BookingController::class, 'show']);
        Route::post('bookings', [BookingController::class, 'store']);
        Route::post('bookings/{booking}/cancel', [BookingController::class, 'cancel']);

        // Ongkos — Modul 3 (Shiddiq)
        Route::get('cost-shares', [CostShareController::class, 'index']);
        Route::post('cost-shares/{costShare}/declare-payment', [CostShareController::class, 'declarePayment']);

        // Rating  — Modul 4 (Duha): /trips
    });
});
