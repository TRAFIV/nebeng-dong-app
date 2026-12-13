# Kontrak REST API Nebeng Dong — DRAF

> Status: **draf untuk disepakati tim**. Konvensi umum, Akun dasar dan Rute
> sudah dibuat di server (`server/`, Laravel) dan aplikasi (`lib/core/network/`,
> `RemoteRideRepository`). Bagian modul lain masih kerangka; pemilik modul
> mengisi bentuk JSON-nya lalu tim menyetujui sebelum server dan aplikasi dibuat.
> Cara menjalankan server dan menambah endpoint: `server/README.md`.

Keputusan dasar (PROGRESS 3 November 2026):

- Server milik kelompok sendiri, REST + JSON. Data **tidak** dikelola di layanan
  pihak ketiga (Supabase/Firebase dsb.).
- Aplikasi mobile hanya role **penumpang**. Tindakan pengemudi (posting rute,
  terima/tolak, selesaikan perjalanan, konfirmasi pembayaran) dilakukan **admin**
  lewat panel admin di server.
- **FCM hanya untuk notifikasi.** Isi notifikasi cukup jenis dan ID; aplikasi
  mengambil data terbarunya dari REST API.

## 1. Konvensi umum (berlaku untuk semua endpoint)

Semua tanggal dan jam memakai **WIB** (`Asia/Jakarta`), termasuk arti "hari ini".

| Hal | Aturan |
|---|---|
| Alamat dasar | `https://<server>/api/v1`, diisi lewat `--dart-define=API_BASE_URL=...` |
| Format | JSON UTF-8, nama kolom `snake_case` |
| ID | dikirim sebagai angka atau teks; aplikasi menyimpannya sebagai teks |
| Waktu | tanggal-waktu ISO 8601 (`2026-11-12T07:30:00+07:00`); jam cabut rute boleh teks `HH.mm` |
| Uang | rupiah bulat (`int`), tanpa desimal |
| Koordinat | objek tempat memakai `lat`/`lng`; garis jalur memakai urutan GeoJSON `[lng, lat]` |
| Login | header `Authorization: Bearer <token>` dari `POST /auth/login` atau `POST /auth/register` |
| Sukses | `{"data": ...}`; kode 200/201, atau 204 tanpa isi |
| Gagal | `{"message": "Pesan untuk pengguna", "errors": {"kolom": ["pesan"]}}` |

Kode status dan artinya di aplikasi (`ApiErrorKind`):

| Kode | Arti | Contoh |
|---|---|---|
| 401 | `unauthorized` — belum masuk / token kedaluwarsa | aplikasi kembali ke Login |
| 403 | `forbidden` — bukan datanya | membuka pesanan orang lain |
| 404 | `notFound` | pesanan sudah dihapus |
| 409 | `conflict` — bentrok dengan keadaan data | kursi sudah penuh, rating ganda |
| 422 | `validation` — isian ditolak; detail di `errors` | titik jemput kosong |
| 429 | `server` — terlalu sering; pesannya dari server | daftar berkali-kali |
| 5xx | `server` | server bermasalah |

`message` sebaiknya kalimat Bahasa Indonesia yang ramah, karena aplikasi
menampilkannya apa adanya.

## 2. Endpoint per modul

| Modul (pemilik) | Metode & alamat | Keterangan |
|---|---|---|
| Akun (Mikail) | `POST /auth/register` | **sudah ada**: `{name, email, password}` → 201 `{token, user}` (langsung masuk); email harus `@student.unand.ac.id` dan belum terdaftar, password 8–72 karakter, selain itu 422; maks. 30 permintaan per menit per IP (429) |
| | `POST /auth/login` | **sudah ada (dasar)**: `{email, password}` → `{token, user: {id, name, email, role}}`; salah → 422 |
| | `POST /auth/logout` | **sudah ada**: mencabut token, 204 |
| | `GET /me` | **sudah ada**: profil penumpang yang masuk |
| | `POST /devices` | **sudah ada**: `{fcm_token, platform?}` → 204; token ikut akun terakhir yang masuk di HP itu |
| | `DELETE /devices` | **sudah ada**: `{fcm_token}` → 204; dipanggil sebelum keluar |
| Rute (Mikail) | `GET /rides[?date=YYYY-MM-DD]` | **sudah ada**: tebengan aktif yang belum penuh, opsional hanya yang jalan di tanggal itu, boleh tanpa login — **bagian 3** |
| Pesanan (Taris) | `GET /bookings` | pesanan milik penumpang |
| | `GET /bookings/{id}` | detail satu pesanan |
| | `POST /bookings` | `{ride_id, trip_date, pickup_location, note?}` — `trip_date` `YYYY-MM-DD`, maks. 7 hari ke depan, harus hari jalan rute |
| | `POST /bookings/{id}/cancel` | batal sesuai aturan status |
| Ongkos (Shiddiq) | `GET /cost-shares` | ongkos milik penumpang |
| | `POST /cost-shares/{id}/declare-payment` | "Sudah bayar"; idempotent |
| Rating (Duha) | `GET /trips?status=completed` | riwayat perjalanan selesai |
| | `POST /trips/{id}/rating` | `{score: 1..5, comment}`; 409 bila sudah dinilai |
| Admin (server) | panel web | posting rute, terima/tolak, selesaikan perjalanan, konfirmasi bayar — tidak dipakai aplikasi mobile |

Daftar status yang disepakati:

- pesanan: `waiting`, `accepted`, `rejected`, `cancelled`
- pembayaran: `unreported`, `awaiting_confirmation`, `confirmed`
- perjalanan: `scheduled`, `completed`

## 3. Rute — `GET /rides` (sudah dipakai aplikasi)

Mengembalikan tebengan aktif yang belum penuh. Pencocokan "searah" untuk saat
ini tetap dihitung di aplikasi (`RouteMatcher`), jadi server cukup mengirim jalur
lengkap tiap rute.

Parameter opsional `date=YYYY-MM-DD`: hanya rute yang `run_date`-nya tanggal itu, atau yang `schedule_days`-nya memuat
hari itu (rute tanpa daftar hari tidak disaring). Format salah → 422
`errors.date`. Aplikasi mengirim tanggal yang dicari penumpang, lalu menyaring
jam ±15 menit dari perkiraan jam lewat titik jemput.

`seats_available` dihitung **per tanggal** lewat `Ride::seatsLeftOn($date)`
(kapasitas − kursi pesanan diterima di tanggal itu). Rute yang habis di tanggal
itu, atau sudah cabut hari ini, tidak dikirim. Tanpa `date`, yang dipakai adalah
tanggal jalan terdekat yang belum cabut. `driver.rating` dan `driver.trip_count`
berubah sendiri dari penilaian dan perjalanan selesai. Kolom lama `rides.seats_available` tidak dipakai lagi.

```json
{
  "data": [
    {
      "id": 7,
      "driver": { "id": 5, "name": "Taris Rafivdean", "rating": 4.8, "trip_count": 32, "vehicle_type": "car" },
      "origin": {
        "label": "Jl. Khatib Sulaiman",
        "address": "Jalan Khatib Sulaiman, Ulak Karang Utara, Padang",
        "lat": -0.9099249,
        "lng": 100.3548088
      },
      "destination": {
        "label": "Kampus Unand Limau Manis",
        "address": "Universitas Andalas, Limau Manis, Padang",
        "lat": -0.9148733,
        "lng": 100.4627099
      },
      "schedule": "Senin–Jumat",
      "schedule_days": [1, 2, 3, 4, 5],
      "run_date": null,
      "departure_time": "07.30",
      "seat_capacity": 3,
      "seats_available": 2,
      "fare_per_person": 5000,
      "route": {
        "distance_m": 13400,
        "duration_s": 1500,
        "coordinates": [[100.3548088, -0.9099249], [100.4627099, -0.9148733]]
      }
    }
  ]
}
```

| Kolom | Tipe | Wajib | Catatan |
|---|---|---|---|
| `id` | angka/teks | ya | |
| `driver.id` | bulat | ya | identitas pengemudi untuk membuka ulasan di bagian 4.3.3 |
| `driver.name`, `driver.rating`, `driver.trip_count` | teks, angka, bulat | ya | profil publik saja, tanpa email/HP |
| `driver.vehicle_type` | `car` / `motor` | ya (server baru) | kendaraan untuk tebengan ini (`rides.vehicle_type`), bisa berbeda di tebengan lain pengemudi yang sama; dipakai filter Mobil/Motor dan gambar kendaraan; motor = 1 penumpang. Aplikasi menebak dari kapasitas bila tidak ada |
| `origin`, `destination` | objek tempat | ya | `address` boleh tidak ada |
| `schedule` | teks | ya | label dari hari jalan, contoh `Senin–Jumat`; tidak ditampilkan ke penumpang |
| `schedule_days` | daftar bulat 1–7 / null | ya (server baru) | tebengan rutin: hari jalan ISO, 1 = Senin … 7 = Minggu; null = tidak diketahui atau sekali jalan |
| `run_date` | `YYYY-MM-DD` / null | tidak | tebengan sekali jalan: tanggalnya (`schedule` berisi "Sel, 15 Des"); null = rutin. Hilang dari daftar setelah jam cabutnya lewat |
| `departure_time` | teks `HH.mm` | ya | dipakai filter jam |
| `seat_capacity`, `seats_available` | bulat | ya | sisa kursi dihitung server (FR-04) |
| `fare_per_person` | bulat | ya | `0` = ongkos belum diatur, bukan gratis |
| `route.coordinates` | daftar `[lng, lat]` | ya | minimal 2 titik |
| `route.distance_m`, `route.duration_s` | angka | ya | jarak > 0 |

Pembaca JSON-nya: `lib/features/ride_search/data/ride_json.dart`.

## 4. Pesanan, Ongkos, Akun, Rating — diisi pemilik modul

Untuk setiap endpoint di bagian 2, pemilik menuliskan contoh JSON dan tabel
kolom seperti bagian 3, termasuk pesan error yang mungkin (422/409). Setelah
disetujui, bentuk ini menjadi acuan server dan `*_json.dart` di aplikasi.

### 4.1 Ongkos (Shiddiq) — `GET /cost-shares`, `POST /cost-shares/{id}/declare-payment`

Ongkos satu penumpang untuk satu perjalanan (FR-09–FR-12). Baris ini
dibuat **otomatis saat admin menerima pesanan** (`booking_id` terisi, data
perjalanan disalin dari pesanan) dan dihapus bila pesanan itu dibatalkan sebelum
selesai. Admin tetap bisa mencatat manual untuk perjalanan di luar aplikasi;
baris seperti itu `booking_id`-nya `null`.

`GET /cost-shares` (wajib login): daftar ongkos milik penumpang yang masuk,
terbaru dulu. Tidak membaca ongkos penumpang lain.

```json
{
  "data": [
    {
      "id": 12,
      "booking_id": null,
      "ride_id": 7,
      "driver_name": "Taris Rafivdean",
      "origin": "Jl. Khatib Sulaiman",
      "destination": "Kampus Unand Limau Manis",
      "trip_date": "2026-11-20",
      "trip_status": "completed",
      "fare_per_person": 5000,
      "passenger_count": 3,
      "payment_status": "awaiting_confirmation",
      "declared_at": "2026-11-20T09:10:00+07:00",
      "confirmed_at": null
    }
  ]
}
```

| Kolom | Tipe | Keterangan |
|---|---|---|
| `id` | int | |
| `booking_id` | int atau `null` | kunci pesanan Modul 2; `null` = dicatat manual oleh admin |
| `ride_id` | int | |
| `driver_name`, `origin`, `destination` | teks | salinan saat baris dibuat, tidak ikut berubah bila rute diedit kemudian |
| `trip_date` | teks `YYYY-MM-DD` | |
| `trip_status` | teks | `scheduled` \| `completed` |
| `fare_per_person` | int atau `null` | `null` = ongkos belum diatur, bukan gratis |
| `passenger_count` | int atau `null` | jumlah penumpang perjalanan ini; dihitung dari pesanan yang diterima di rute dan tanggal itu, bisa diubah admin; `null` = belum diatur. Total ongkos = `fare_per_person` × `passenger_count`, dihitung di aplikasi |
| `payment_status` | teks | `unreported` \| `awaiting_confirmation` \| `confirmed` |
| `declared_at`, `confirmed_at` | teks ISO 8601 atau `null` | |

Pembaca JSON-nya: `lib/features/costs/data/cost_share_json.dart`.

`POST /cost-shares/{id}/declare-payment` (wajib login, pemilik saja): mencatat
deklarasi "Sudah bayar" di luar aplikasi. **Idempotent**: dipanggil ulang saat
sudah `awaiting_confirmation` mengembalikan data yang sama (200), bukan error.
Jawaban sukses mengirim satu objek `CostShare` (bentuk sama seperti di atas,
tanpa pembungkus daftar).

Gagal:

| Kode | Kapan |
|---|---|
| 403 | bukan pemilik baris ongkos itu |
| 404 | `id` tidak ada |
| 409 | perjalanan belum selesai, ongkos belum diatur, atau sudah `confirmed` — `message` menjelaskan alasannya dalam Bahasa Indonesia |

### 4.2 Pesanan (Taris) — `GET /bookings`, `GET /bookings/{id}`, `POST /bookings`, `POST /bookings/{id}/cancel`

Permintaan dan pemantauan pemesanan tebengan sisi penumpang (FR-05–FR-08).
Semua endpoint wajib login (`auth:sanctum`) dan hanya mengakses pesanan milik
penumpang yang sedang masuk (`$request->user()`). Keputusan terima/tolak
dilakukan admin di panel `/admin`, bukan dari aplikasi mobile.

Aturan kuota kursi per tanggal (FR-04):

- Pesanan baru selalu berstatus `waiting` dan **tidak mengurangi kuota**.
- Sisa kursi untuk satu rute pada `trip_date` tertentu dihitung lewat
  `Ride::seatsLeftOn($date)` = `seat_capacity - jumlah seats pesanan accepted`
  pada `(ride_id, trip_date)`. Pesanan pada tanggal berbeda tidak saling
  mengurangi kuota.
- Saat admin menerima pesanan di panel, server memeriksa kuota lewat
  `Ride::seatsLeftOn($date)` di dalam transaksi; bila kursi habis, penerimaan
  ditolak. Jika pesanan `accepted` dibatalkan penumpang, kuota pada tanggal
  itu otomatis kembali tersedia.
- **Terima** langsung membuat ongkos (Modul 3) dan perjalanan (Modul 4) lalu
  mengisi `cost_share_id` dan `trip_id` (`App\Services\BookingTripRecords`).
  Batal sesudah diterima menghapus keduanya dan mengosongkan tautannya.
  **Ongkos → Tandai selesai** mengubah `trip_status` pesanan jadi `completed`.
- Tombol "Lihat ongkos" tampil
  bila `trip_status = completed` dan `cost_share_id != null`; tombol "Nilai
  pengemudi" tampil bila `trip_status = completed` dan `trip_id != null`
  (memakai `trip_id` ke `POST /trips/{id}/rating`).

#### Bentuk objek `Booking`

```json
{
  "id": 21,
  "ride_id": 7,
  "cost_share_id": null,
  "trip_id": null,
  "rating_score": null,
  "driver": {
    "name": "Taris Rafivdean",
    "rating": 4.8,
    "trip_count": 32,
    "vehicle_type": "car"
  },
  "origin": "Jl. Khatib Sulaiman",
  "destination": "Kampus Unand Limau Manis",
  "trip_date": "2026-12-12",
  "departure_time": "07.30",
  "seats": 1,
  "fare_per_person": 5000,
  "pickup_location": "Halte Trans Padang Ulak Karang",
  "pickup_lat": -0.910215,
  "pickup_lng": 100.35512,
  "note": "Pakai jaket hijau",
  "status": "accepted",
  "trip_status": "scheduled",
  "created_at": "2026-12-10T07:12:00+07:00",
  "decided_at": "2026-12-10T07:15:00+07:00",
  "cancelled_at": null,
  "updated_at": "2026-12-10T07:15:00+07:00"
}
```

| Kolom | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `id` | int | ya | |
| `ride_id` | int | ya | referensi ke rute (`rides.id`) |
| `cost_share_id` | int atau `null` | ya | ID baris ongkos Modul 3; `null` sebelum diterima atau sesudah batal |
| `trip_id` | int atau `null` | ya | ID perjalanan Modul 4 (`trips.id`); `null` sebelum diterima atau sesudah batal |
| `rating_score` | int 1–5 atau `null` | ya | bintang yang sudah diberikan; `null` = belum dinilai, tombol "Nilai pengemudi" hanya tampil saat `null` |
| `driver.name`, `driver.rating`, `driver.trip_count`, `driver.vehicle_type` | teks, angka, bulat, `car`\|`motor` | ya | profil publik pengemudi (tanpa nomor HP/email) |
| `origin`, `destination` | teks | ya | salinan label asal/tujuan saat pesanan dibuat |
| `trip_date` | teks `YYYY-MM-DD` | ya | tanggal berangkat pilihan penumpang |
| `departure_time` | teks `HH.mm` | ya | jam cabut rute |
| `seats` | int | ya | jumlah kursi yang dipesan (bawaan `1`) |
| `fare_per_person` | int | ya | salinan ongkos saat pesanan dibuat (`0` = belum diatur) |
| `pickup_location` | teks | ya | alamat/patokan titik jemput penumpang |
| `pickup_lat`, `pickup_lng` | angka atau `null` | ya | koordinat pin titik jemput; `null` bila ketik manual |
| `note` | teks atau `null` | ya | catatan opsional untuk pengemudi |
| `status` | teks | ya | `waiting` \| `accepted` \| `rejected` \| `cancelled` |
| `trip_status` | teks | ya | `scheduled` \| `completed` |
| `created_at` | teks ISO 8601 | ya | waktu permintaan dikirim (linimasa) |
| `decided_at` | teks ISO 8601 atau `null` | ya | waktu admin terima/tolak; UI tampilkan `-` bila `null` |
| `cancelled_at` | teks ISO 8601 atau `null` | ya | waktu penumpang membatalkan; UI tampilkan `-` bila `null` |
| `updated_at` | teks ISO 8601 | ya | waktu pembaruan terakhir |

Pembaca JSON-nya: `lib/features/booking/data/booking_json.dart`.

`GET /bookings` (wajib login): daftar pesanan milik penumpang yang masuk,
terbaru dulu (`created_at DESC`, `id DESC`).

`GET /bookings/{id}` (wajib login, pemilik saja): detail satu pesanan, ditambah
`route` (`distance_m`, `duration_s`, `coordinates`, bentuknya sama dengan
`GET /rides`; `null` bila rutenya belum punya jalur). Aplikasi memakainya untuk
perkiraan perjalanan dari jadwal, bukan pelacakan GPS. Daftar `GET /bookings`
tidak memuat `route`.
Gagal: `403` bukan pemilik, `404` tidak ditemukan.

`POST /bookings` (wajib login): mengajukan permintaan tebengan baru dengan
status awal `waiting` dan `trip_status` awal `scheduled`.

```json
{
  "ride_id": 7,
  "trip_date": "2026-12-12",
  "seats": 1,
  "pickup_location": "Halte Trans Padang Ulak Karang",
  "pickup_lat": -0.910215,
  "pickup_lng": 100.35512,
  "note": "Pakai jaket hijau"
}
```

Sukses **201** mengembalikan satu objek `Booking` di dalam `{"data": ...}`.
Gagal:

| Kode | Kapan |
|---|---|
| 422 | `ride_id` tidak valid/nonaktif, `trip_date` bukan `YYYY-MM-DD`/di masa lalu/> 7 hari ke depan/bukan tanggal atau hari jalan rute (`run_date`, `schedule_days`)/sudah cabut hari ini, `seats` < 1, `pickup_location` kosong/< 3 karakter, `pickup_lat`/`pickup_lng` tidak berpasangan/di luar rentang/tidak di jalur rute (toleransi 30 m) (`errors.pickup_location`), atau `note` diisi < 3 / > 200 karakter |
| 409 | kursi rute pada `trip_date` tersebut sudah penuh (`Ride::seatsLeftOn($date) < seats`) atau penumpang sudah punya pesanan aktif (`waiting`/`accepted`) untuk `ride_id` dan `trip_date` yang sama |

`POST /bookings/{id}/cancel` (wajib login, pemilik saja, tanpa body): membatalkan
pesanan milik sendiri. Sukses **200** mengembalikan satu objek `Booking` dengan
`status = "cancelled"` dan `cancelled_at` terisi.

Gagal:

| Kode | Kapan |
|---|---|
| 403 | bukan pemilik pesanan |
| 404 | `id` tidak ada |
| 409 | pesanan sudah `rejected`, sudah `cancelled`, `trip_status` sudah `completed`, atau pesanan `accepted` yang sudah berangkat (hanya admin yang bisa membatalkannya) |

### 4.3. Reputasi & Profil (Duha) — GET /me, GET /me/summary, GET /trips, POST /trips/{id}/rating

Status 11 Desember 2026: digabung ke `integrasi` dan dipasang di VPS. Semua endpoint di
bawah menggunakan bearer token penumpang. Server menentukan pemilik dari
sesi; ID penumpang yang dikirim klien tidak digunakan sebagai otorisasi.

`GET /me` mengikuti endpoint akun yang sudah ada. Flutter membaca `id`,
`name`, dan `email`.
Tombol Keluar menggunakan `POST /auth/logout` dari modul autentikasi;
respons sukses 204 dan sesi aktif dicabut.

`GET /me/summary`:

```json
{
  "data": {
    "completed_trips": 2,
    "rated_trips": 1,
    "total_trip_fare": 10000,
    "confirmed_paid": 5000,
    "cost_summary_available": true
  }
}
```

| Kolom | Tipe | Arti |
|---|---|---|
| `completed_trips` | integer ≥ 0 | Trip milik penumpang yang sudah selesai |
| `rated_trips` | integer ≥ 0 | Trip selesai yang sudah diberi rating |
| `total_trip_fare` | integer rupiah ≥ 0 | Total ongkos trip selesai, **bukan pelunasan** |
| `confirmed_paid` | integer rupiah ≥ 0 | Jumlah `fare_per_person` dari ongkos milik penumpang yang `payment_status = confirmed` (Modul 3) |
| `cost_summary_available` | boolean | `true` sejak tersambung ke ongkos (11 Desember 2026); aplikasi baru menampilkan nilai lunas bila `true` |

`GET /trips?status=completed` menerima filter opsional `completed` atau
`scheduled`. Tanpa filter mengembalikan keduanya. Daftar hanya milik akun
aktif, diurutkan tanggal dan ID menurun; kosong mengembalikan `data: []`.

```json
{
  "data": [{
    "id": 12,
    "passenger_id": 3,
    "driver": {"id": 5, "name": "Taris Rafivdean"},
    "origin": "Jl. Khatib Sulaiman",
    "destination": "Kampus Unand",
    "trip_date": "2026-12-06",
    "status": "completed",
    "fare": 5000,
    "rating": {"score": 4, "comment": "Ramah dan tepat waktu"}
  }]
}
```

`rating` bernilai null sebelum dinilai. `score` integer 1–5, `comment` teks
maksimal 200 karakter, `trip_date` tanggal `YYYY-MM-DD`, ID server berupa
integer. Lokasi dan ongkos merupakan snapshot perjalanan.

`POST /trips/12/rating`:

**ID pada URL adalah `trip.id`, bukan `booking.id`.** Respons Booking belum
terhubung ke trip pada cabang ini. POST rating kedua pada trip yang sama
menghasilkan 409; bukan sukses berulang seperti deklarasi pembayaran.

```json
{"score": 4, "comment": "Ramah dan tepat waktu"}
```

Sukses **200** mengembalikan satu objek trip dalam `data` dengan rating
tersimpan, bukan daftar. Komentar opsional; null atau kosong disimpan sebagai
teks kosong. Tidak ada update/delete rating pada tahap ini.

| Status | Kondisi |
|---|---|
| 401 | Belum login atau token tidak berlaku |
| 403 | Akun bukan penumpang |
| 404 | Trip tidak ditemukan atau bukan milik penumpang |
| 409 | Trip belum selesai atau sudah dinilai |
| 422 | Bintang tidak valid, komentar terlalu panjang, atau filter status salah |

Contoh validasi server:

```json
{"message":"Pilih bintang dulu, ya!","errors":{"score":["Pilih bintang dulu, ya!"]}}
```

Pembuatan trip dari booking diterima belum terhubung. Usulan ke Taris:
satu trip per kombinasi penumpang/rute/tanggal, snapshot dibuat server dalam
transaksi penerimaan booking. Perlu keputusan tim tentang relasi booking dan
pembatalan sebelum produksi. Admin menyelesaikan trip dari panel, tidak ada
endpoint mobile untuk menyelesaikannya.

#### 4.3.1. Registrasi perangkat — POST /devices

Memakai fondasi notifikasi bersama (bagian 5): tabel `devices`,
`POST`/`DELETE /devices`, dan `PushNotifier`. Saat penggabungan
11 Desember 2026, `POST /devices` versi cabang Duha (tabel
`passenger_devices`) dilepas supaya hanya ada satu daftar token. Aplikasi
mendaftarkan token lewat `PushRegistrationViewModel` setelah masuk.

#### 4.3.2. Sambungan dengan modul lain (12 Desember 2026)

Satu pesanan diterima = satu perjalanan = satu ongkos.

1. **Terima pesanan** (Taris) membuat trip `scheduled` dan ongkosnya.
2. **Batal** setelah diterima menghapus trip dan ongkos yang belum selesai.
3. **Ongkos → Tandai selesai** (`App\Services\CompleteCostShareTrip`)
   menyelesaikan ongkos, trip, dan pesanan sekaligus, lalu mengirim satu
   notifikasi `cost_share`. Menu Perjalanan hanya untuk melihat.
4. **Nilai:** aplikasi memanggil `POST /trips/{trip_id}/rating`.
5. **Rekap:** `confirmed_paid` hanya menjumlahkan ongkos `confirmed`, bukan
   `awaiting_confirmation`. Ongkos belum diatur (null) dicatat `trips.fare = 0`.

#### 4.3.3. Ulasan pengemudi — `GET /drivers/{id}/ratings?page=1`

Penumpang yang sudah masuk memakai `driver.id` dari `GET /rides`. Halaman dimulai dari 1 dan memuat hingga 10 ulasan. Urutan mengikuti waktu penilaian terbaru, lalu ID penilaian terbesar jika waktunya sama. Tanggal mengikuti WIB.

```json
{
  "data": {
    "summary": {
      "average": 4.5,
      "total": 2,
      "distribution": {"1": 0, "2": 0, "3": 0, "4": 1, "5": 1}
    },
    "reviews": [
      {"reviewer_name": "Siti R.", "score": 5, "comment": "Ramah", "created_at": "2026-12-13"},
      {"reviewer_name": "A***", "score": 4, "comment": "", "created_at": "2026-12-10"}
    ],
    "meta": {"current_page": 1, "last_page": 1, "per_page": 10}
  }
}
```

Ringkasan mencakup seluruh penilaian perjalanan selesai milik pengemudi tersebut, termasuk yang komentarnya kosong. Rata-rata dibulatkan satu angka desimal. Rating awal dan jumlah perjalanan contoh tidak ikut dihitung. Jika belum ada ulasan, `average` bernilai `null`, semua hitungan nol dan `reviews` kosong.

Server menyingkat nama menjadi nama depan dan inisial terakhir. Nama satu kata hanya menampilkan inisial dan tiga tanda bintang. Respons tidak menyertakan email akun, ID penumpang, rute maupun titik jemput. Teks komentar menyamarkan alamat email dan kecocokan nama lengkap penulis. Penumpang tetap perlu menghindari data pribadi dalam komentar.

Kode kegagalan meliputi 401 untuk sesi tidak sah, 403 untuk pengguna selain penumpang, 404 untuk pengemudi yang tidak ditemukan dan 422 untuk nomor halaman yang tidak valid.

## 5. Notifikasi (FCM)

Server mengirim notifikasi saat admin mengubah status, lewat satu pintu bersama
`App\Services\PushNotifier` (Mikail). Pemilik modul cukup memanggil, di aksi
admin modulnya:

```php
app(\App\Services\PushNotifier::class)->send($user, 'booking', $booking->id,
    'Pesananmu diterima!', 'Siap-siap di titik jemput ya.');
```

Token yang sudah tidak berlaku dihapus otomatis. Tanpa kunci Firebase
(`FCM_CREDENTIALS` kosong) notifikasi dilewati dan dicatat di log, fitur lain
tetap jalan. Isi data cukup:

```json
{ "type": "booking", "id": "123" }
```

`type`: `booking`, `cost_share`, `trip`, `summary` (ringkasan berkala FR-16). Aplikasi lalu memuat ulang repository
terkait dari REST API. Tidak ada data aplikasi lain yang dikirim lewat FCM.
