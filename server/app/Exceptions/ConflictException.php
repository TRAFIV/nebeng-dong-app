<?php

namespace App\Exceptions;

use Exception;

/**
 * Permintaan bentrok dengan keadaan data saat ini (HTTP 409), misalnya
 * kursi sudah penuh, rating ganda, atau ongkos sudah terkonfirmasi.
 * Render-nya didaftarkan di `bootstrap/app.php`. Pesan ditulis Bahasa
 * Indonesia karena ditampilkan ke pengguna apa adanya.
 */
class ConflictException extends Exception
{
}
