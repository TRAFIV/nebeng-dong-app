<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Kebijakan Privasi · Nebeng Dong</title>
    <link rel="icon" href="{{ asset('nebeng-admin/favicon.svg') }}">
    <link rel="stylesheet" href="{{ asset('nebeng-admin/fonts.css') }}">
    <style>
        body { margin: 0; background: #F5F6FA; color: #1B2440; font: 500 16px/1.6 'Plus Jakarta Sans', sans-serif; }
        header { background: linear-gradient(90deg, #C2380F, #C73A13 65%, #E9461D); color: #fff; padding: 40px 20px; }
        header > *, main { max-width: 720px; margin: 0 auto; }
        main { padding: 24px 20px 56px; }
        h1 { font-size: 28px; line-height: 1.3; }
        h2 { font-size: 18px; margin: 28px 0 8px; }
        a { color: #C2380F; }
        .tombol { display: inline-block; background: #C73A13; color: #fff; padding: 12px 20px; border-radius: 12px; font-weight: 700; text-decoration: none; }
    </style>
</head>
<body>
<header>
    <h1>Kebijakan Privasi Nebeng Dong</h1>
    <p>Berlaku sejak 13 Desember 2026</p>
</header>
<main>
    <p>Nebeng Dong adalah proyek mahasiswa Universitas Andalas. Halaman ini menjelaskan data yang dipakai aplikasi dan untuk apa.</p>

    <h2>Data yang kami simpan</h2>
    <ul>
        <li><strong>Akun:</strong> nama, email mahasiswa, dan kata sandi dalam bentuk terenkripsi satu arah.</li>
        <li><strong>Pesanan:</strong> tebengan yang dipesan, tanggal, titik jemput, dan catatan yang kamu tulis.</li>
        <li><strong>Ongkos dan penilaian:</strong> status pembayaran yang kamu laporkan, bintang, dan ulasanmu. Pembayaran tidak diproses lewat aplikasi.</li>
        <li><strong>Token notifikasi</strong> HP-mu, supaya kabar pesanan bisa dikirim. Dihapus saat kamu keluar.</li>
    </ul>

    <h2>Lokasi</h2>
    <p>Kalau diizinkan, aplikasi membaca lokasimu sekali untuk mengisi kolom "Dari". Lokasi ini tidak disimpan di server kami dan tidak dilacak terus-menerus. Koordinatnya dikirim ke layanan peta untuk mencari nama tempat. Yang tersimpan hanya titik jemput yang kamu pilih saat memesan. Tanpa izin lokasi, kamu tetap bisa memilih tempat sendiri.</p>

    <h2>Layanan pihak ketiga</h2>
    <ul>
        <li><strong>OpenStreetMap</strong> untuk gambar peta, dan <strong>Photon</strong> untuk mencari tempat dan alamat.</li>
        <li><strong>Firebase Cloud Messaging</strong> dari Google untuk mengirim notifikasi.</li>
    </ul>
    <p>Data tidak dijual dan tidak dipakai untuk iklan.</p>

    <h2>Siapa yang bisa melihat</h2>
    <p>Pesanan, ongkos, dan riwayatmu hanya bisa dilihat olehmu dan admin. Nama, titik jemput, dan catatanmu dipakai admin untuk mengatur jemputan dengan pengemudi.</p>

    <p>Penumpang lain yang sudah masuk bisa melihat nama singkatmu (misalnya Siti R.), bintang, isi ulasan, dan tanggal penilaian di halaman pengemudi. Jangan cantumkan email, nomor telepon, atau lokasi pribadi dalam komentar.</p>

    <h2>Menghapus akun</h2>
    <p>Minta penghapusan akun beserta datanya ke admin Nebeng Dong
        @if (config('app.contact_email'))
            lewat <a href="mailto:{{ config('app.contact_email') }}">{{ config('app.contact_email') }}</a>.
        @else
            yang mengurus akunmu.
        @endif
    </p>
</main>
</body>
</html>
