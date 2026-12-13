<?php

use Illuminate\Support\Facades\Route;

Route::view('/', 'beranda');
// Wajib ada untuk toko aplikasi; dibuka juga dari halaman Daftar.
Route::view('/privasi', 'privasi');
