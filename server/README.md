# Server Nebeng Dong

REST API dan panel admin untuk aplikasi Nebeng Dong: Laravel 13, Sanctum (token
login), Filament 5 (panel admin), MySQL 8.4, dijalankan dengan Docker.

- Kontrak API: [`../docs/api/kontrak-api.md`](../docs/api/kontrak-api.md)
- Sisi aplikasi Flutter: [`../docs/architecture/panduan-backend-flutter.md`](../docs/architecture/panduan-backend-flutter.md)

Semua data aplikasi disimpan di database server ini, bukan di layanan pihak
ketiga. Tindakan pengemudi (posting rute, terima/tolak, selesaikan perjalanan,
konfirmasi pembayaran) dilakukan admin di panel `/admin`.

## 1. Menjalankan di laptop

Butuh: Docker Desktop (menyala) dan Git. Tidak perlu memasang PHP/Composer.

```bash
cd server
cp .env.example .env
# Isi DB_PASSWORD, DB_ROOT_PASSWORD dan ADMIN_PASSWORD di .env (bebas, asal tidak kosong).

docker compose up -d                                  # pertama kali ±1 menit (composer install otomatis)
docker compose exec app php artisan key:generate
docker compose exec app php artisan migrate --seed    # tabel + admin + data demo
```

| Alamat | Isi |
|---|---|
| http://localhost:8000/up | cek server hidup |
| http://localhost:8000/api/v1/rides | daftar rute (JSON) |
| http://localhost:8000/admin | panel admin — masuk dengan `ADMIN_EMAIL` / `ADMIN_PASSWORD` |

Membuat rute di admin: pilih **Sekali jalan** (satu tanggal, lalu hilang sendiri
dari aplikasi) atau **Rutin tiap minggu** (centang harinya), cari asal dan tujuan di
peta, lalu simpan. Jenis dan tanggalnya dikunci selama masih ada pesanan. Mobil
atau motor dipilih per rute; yang di data pengemudi hanya pilihan awalnya. Jalur jalan dihitung otomatis lewat layanan rute OSRM (atau
tekan **Hitung jalur otomatis** untuk melihatnya dulu). Server perlu akses internet
ke `routing.openstreetmap.de`; alamat lain bisa diatur dengan `ROUTING_URL` di `.env`.

Akun penumpang demo di laptop: `mikail@student.unand.ac.id` / `nebengdong` (dibuat `DemoSeeder`,
tidak pernah di production; di VPS jangan memakai kata sandi ini).

Penumpang lain mendaftar sendiri di aplikasi (**Daftar dulu, yuk**) dengan email
`@student.unand.ac.id`. Kepemilikan emailnya belum dibuktikan (belum ada kode
verifikasi). Yang lupa kata sandi dibantu lewat menu **Penumpang → Ganti kata
sandi**; sesi lamanya di semua HP langsung berakhir.

Perintah yang sering dipakai:

```bash
docker compose exec app php artisan test        # tes server
docker compose exec app php artisan migrate     # setelah ada migrasi baru dari teman
docker compose exec app composer install        # setelah composer.json berubah
docker compose logs -f app                      # melihat log
docker compose down                             # mematikan (data tetap tersimpan)
```

## 2. Menyambungkan aplikasi Flutter

Server di laptop memakai `http://`. Build **debug** aplikasi sudah diizinkan
memakai `http://`; build rilis tetap wajib HTTPS.

Dengan HP tersambung kabel USB:

```bash
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Tanpa `API_BASE_URL`, aplikasi tetap memakai data latihan. Di layar Hasil, tulisan
"Data latihan" hilang bila data datang dari server.

## 3. Menambah endpoint modulmu

Ikuti contoh modul Rute. Urutannya:

| Langkah | Contoh Rute | Perintah pembuat |
|---|---|---|
| 1. Tabel | `database/migrations/*_create_rides_table.php` | `php artisan make:migration create_bookings_table` |
| 2. Model + factory | `app/Models/Ride.php`, `database/factories/RideFactory.php` | `php artisan make:model Booking -f` |
| 3. Bentuk JSON (sesuai kontrak) | `app/Http/Resources/RideResource.php` | `php artisan make:resource BookingResource` |
| 4. Controller | `app/Http/Controllers/Api/RideController.php` | `php artisan make:controller Api/BookingController` |
| 5. Alamat | `routes/api.php` (di dalam grup `auth:sanctum` bila butuh login) | — |
| 6. Panel admin | `app/Filament/Resources/Rides/` | `php artisan make:filament-resource Booking --generate` |
| 7. Tes | `tests/Feature/Api/RideApiTest.php`, `tests/Feature/Admin/RideAdminTest.php` | `php artisan make:test Api/BookingApiTest` |

Jalankan perintah pembuat di dalam container, misalnya
`docker compose exec app php artisan make:model Booking -f`.

Aturan bersama:

- Pesan error untuk pengguna dalam Bahasa Indonesia. Validasi menulis pesan
  sendiri (lihat `AuthController::login`); format `{message, errors}` sudah diatur
  di `bootstrap/app.php`.
- Data milik penumpang hanya boleh dibaca pemiliknya: ambil lewat
  `$request->user()`, jangan dari ID yang dikirim aplikasi.
- Data pribadi (nomor HP pengemudi, email orang lain) tidak dikirim ke aplikasi.
- Setiap endpoint punya tes: satu jawaban benar, satu isian salah, satu tanpa
  login/bukan pemilik.

### Gaya panel admin

Panel admin memakai tema "Garis & Titik" yang sama dengan aplikasi. Supaya
halaman modulmu seragam:

- **Menu:** isi `$navigationGroup` (`'Perjalanan'`, `'Keuangan'`, atau grup baru
  seperti `'Pesanan'`) dan ikon Heroicon outline.
- **Bahasa:** label tombol berupa kata kerja yang jelas ("Buat rute",
  "Konfirmasi"), status ditulis untuk admin ("Perlu dikonfirmasi", "Lunas"),
  bukan nama kolom/konstanta. Jangan tampilkan istilah sistem ("Modul 2", ID).
- **Tabel:** status pakai `badge()` + ikon + warna (`warning` = perlu tindakan,
  `success` = beres, `gray` = netral); tambahkan `emptyState…` yang mengarahkan
  admin; kolom kurang penting pakai `visibleFrom('md')` supaya rapi di HP.
- **Aksi:** tindakan admin (terima/tolak, selesaikan) dibuat sebagai aksi baris
  dengan `requiresConfirmation()`, lalu kabari HP penumpang lewat
  `PushNotifier` (contoh: `CostSharesTable`).
- **Perlu ditindak:** pekerjaan yang menunggu admin ditambahkan ke
  `app/Filament/Widgets/ActionQueueWidget.php` dan, bila perlu, angka di menu
  (`getNavigationBadge()`, contoh: `CostShareResource`).
- Aset tema ada di `public/nebeng-admin/` (CSS, font, Leaflet, Si Titik); tidak
  perlu `npm run build`.

## 4. Memasang di VPS

Butuh: VPS Linux dengan Docker + Docker Compose, Git, dan **domain/subdomain**
yang mengarah ke IP VPS (untuk HTTPS gratis dari Let's Encrypt).

```bash
git clone https://github.com/TRAFIV/nebeng-dong-app.git
cd nebeng-dong-app/server
cp .env.example .env
```

Ubah `.env`:

```text
APP_ENV=production
APP_DEBUG=false
APP_URL=https://api.namadomain.com
API_DOMAIN=api.namadomain.com
APP_PORT=127.0.0.1:8000
DB_PASSWORD=<acak, panjang>
DB_ROOT_PASSWORD=<acak, panjang>
ADMIN_EMAIL=<email admin>
ADMIN_PASSWORD=<kuat>
```

Lalu:

```bash
docker compose --profile https up -d
docker compose exec app php artisan key:generate --force
docker compose exec app php artisan migrate --seed --force    # production: hanya akun admin
docker compose exec app php artisan db:seed --class=DemoSeeder --force   # opsional: data demo
```

Panel `/admin` polos tanpa gaya? Aset Filament dibuat skrip Composer; bila skrip
itu sempat gagal (mis. `.env` salah), buat ulang dengan
`docker compose exec app php artisan filament:upgrade`.

**Bila port 80/443 sudah dipakai web server lain** (nginx/OpenResty dari panel
VPS; cek dengan `sudo ss -tlnp | grep -E ':(80|443) '`), jangan pakai
`--profile https`. Jalankan `docker compose up -d`, pilih `APP_PORT`
yang belum terpakai (mis. `127.0.0.1:8081`), lalu buat reverse proxy di web
server itu ke `http://127.0.0.1:8081` dengan header `Host`, `X-Forwarded-For`
dan `X-Forwarded-Proto`, dan aktifkan HTTPS dari sana. Laravel sudah
mempercayai header proxy (`bootstrap/app.php`), jadi tautan tetap `https://`.

Belum punya domain? Pakai `<ip-dengan-strip>.sslip.io` (mis.
`43-157-229-10.sslip.io`), yang otomatis mengarah ke IP VPS dan bisa diberi
sertifikat Let's Encrypt. Ganti dengan domain sendiri kapan saja lewat `.env`.

Buka port 80 dan 443 di firewall VPS. API tersedia di
`https://api.namadomain.com/api/v1` dan aplikasi dijalankan dengan
`--dart-define=API_BASE_URL=https://api.namadomain.com/api/v1`.

### Notifikasi (FCM)

Firebase hanya mengantar notifikasi; data tetap di database server ini.

1. Firebase console → proyek Nebeng Dong → **Project settings → Service accounts
   → Generate new private key**. File JSON itu **rahasia**.
2. Unggah ke VPS sebagai `server/storage/app/private/firebase.json` (folder ini
   tidak masuk Git).
3. Di `.env`: `FCM_CREDENTIALS=storage/app/private/firebase.json`, lalu
   `docker compose exec app php artisan optimize:clear`.

Tanpa langkah ini notifikasi hanya dicatat di log (`storage/logs`).

Memperbarui server setelah ada perubahan di GitHub:

```bash
git pull
docker compose exec app composer install --no-dev --optimize-autoloader
docker compose exec app php artisan migrate --force
docker compose exec app php artisan optimize
```

Jangan pernah menyimpan `.env` di Git; file itu berisi kata sandi.

## Jadwal otomatis (cron)

Pengingat berangkat (`bookings:remind`, tiap 5 menit) dan ringkasan mingguan
(`summary:send`, Minggu 19.00 WIB) hanya terkirim bila VPS menjalankan penjadwal
Laravel tiap menit. Pasang sekali, sesuaikan folder servernya:

```bash
(crontab -l 2>/dev/null | grep -v "artisan schedule:run"; echo '* * * * * cd /folder/server && docker compose exec -T -u www-data app php artisan schedule:run >/dev/null 2>&1') | crontab -
```
