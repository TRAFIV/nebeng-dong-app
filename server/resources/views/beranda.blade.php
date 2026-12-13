<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Nebeng Dong</title>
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
    <h1>Nebeng Dong</h1>
    <p>Searah ke kampus? Nebeng aja, ongkos jadi ringan!</p>
</header>
<main>
    <p>Aplikasi Android untuk mahasiswa Universitas Andalas mencari tebengan yang searah, memesan, dan mencatat patungan ongkos.</p>
    <p><a class="tombol" href="https://github.com/TRAFIV/nebeng-dong-app/releases/latest">Unduh aplikasi</a></p>
    <p><a href="{{ url('/privasi') }}">Kebijakan privasi</a></p>
</main>
</body>
</html>
