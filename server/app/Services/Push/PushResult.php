<?php

namespace App\Services\Push;

/** Hasil pengiriman ke satu token. */
enum PushResult
{
    case Sent;

    /** Token sudah tidak berlaku (aplikasi dihapus/diinstal ulang): hapus. */
    case InvalidToken;

    /** Gagal sementara atau belum dikonfigurasi; token tetap disimpan. */
    case Failed;

    case Skipped;
}
