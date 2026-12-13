# Integrasi Reputasi — Duha

## 1. Posisi pekerjaan

Cabang `api-integrasi-duha` dibuat dari `origin/integrasi` pada commit `9dc2811`.
Perubahan ini belum dipasang ke VPS dan belum menjadi kontrak yang disetujui tim.
Kode lama di cabang `uts-rating-duha` tetap disimpan pada checkout sebelumnya.

Tab Profil sekarang berisi **Profil & Rekap**, pintu masuk **Penilaian**, dan
tombol **Keluar**. Daftar penilaian hanya membantu memilih perjalanan untuk
dinilai dan membaca hasil rating; tidak lagi menampilkan ongkos tetap Rp5.000
atau menu reset demo. Entry point `lib/main_rating.dart` dipindahkan menjadi
harness khusus tes di `test/support/rating_test_app.dart`.

## 2. Alur yang diimplementasikan

1. Buka Profil: `ProfileViewModel` mengambil nama dan email dari `GET /me`,
   lalu rekap dari `GET /me/summary`. Gagal mengambil rekap tidak menghilangkan
   identitas yang sudah berhasil dimuat. Tarik layar untuk mencoba lagi.
2. Buka Penilaian: `RemoteRatingRepository` mengambil perjalanan sendiri yang
   selesai dari `GET /trips?status=completed`.
3. Pilih bintang dan isi komentar opsional. Validasi di `RatingViewModel`
   memeriksa bintang dan panjang komentar; feedback bintang ada di bawah input.
4. Kirim ke `POST /trips/{id}/rating`. Server memeriksa pemilik berdasarkan
   token login, status selesai, rentang bintang, panjang komentar, dan duplikasi.
   Transaksi dengan kunci baris serta indeks unik mencegah rating ganda.
5. Setelah server berhasil, aplikasi kembali ke Penilaian dan memperlihatkan
   bintang, komentar, serta badge **Sudah dinilai**. Kembali ke Profil memuat
   rekap terbaru. Keluar memakai alur logout bersama dan kembali ke Login.

Tanpa `API_BASE_URL`, provider tetap memakai repository lokal untuk latihan.
Label **Data latihan** membedakannya dari data server. Mode lokal bukan bukti
bahwa API di VPS telah dipasang atau berhasil diakses.

## 3. Tabel dan admin

Migrasi baru membuat `trips`, `trip_ratings`, dan `passenger_devices`.
Trip menyimpan snapshot rute, pengemudi, tanggal, dan ongkos saat pesanan
diterima. Admin melihat perjalanan di menu **Perjalanan dan Penilaian**, lalu
memilih **Selesaikan perjalanan**. Penumpang tidak memiliki endpoint untuk
membuat atau menyelesaikan trip. Tanggal masa depan tidak boleh diselesaikan.

Satu trip per penumpang, rute, dan tanggal adalah **usulan saat ini**.
Relasi langsung ke booking dan penanganan booking dibatalkan masih harus
disepakati dengan Taris sebelum produksi.

## 4. Sambungan yang belum tersedia

- **Taris:** tabel booking belum ada pada dasar cabang ini. Saat booking
  diterima, server modul booking perlu membuat trip berstatus `scheduled`
  dalam transaksi yang sama. Gunakan nilai pemilik, pengemudi, tanggal,
  lokasi, dan ongkos dari booking/rute server, jangan dari isian bebas klien.
  Pembatalan harus diperiksa sebelum perjalanan diselesaikan. Tidak ada
  otomatisasi booking palsu pada aplikasi.
- **Shiddiq:** rekap ongkos perjalanan menjumlahkan fare trip selesai.
  Rekap pembayaran belum dihubungkan ke cost share. `confirmed_paid: null`
  berarti belum tersedia; tidak boleh diganti nol atau dianggap sudah lunas.
- **Notifikasi:** endpoint `POST /devices` dan metode Flutter
  `RemoteProfileRepository.registerDevice` tersedia dan dites. Pengambilan
  token FCM, pembaruan token, izin perangkat, dan pengiriman notifikasi belum
  dihubungkan karena konfigurasi Firebase bersama belum ada pada `integrasi`.
  Kode Firebase lokal lama tidak dipindahkan begitu saja: installation ID
  tidak boleh dianggap sebagai token tujuan push FCM. Jangan klaim notifikasi
  sudah berjalan. Panggil registerDevice setelah login dan setiap token FCM
  berubah. Registrasi terikat token sesi; logout menghapusnya melalui FK.
  Pengirim notifikasi nantinya juga harus mengecualikan sesi yang kedaluwarsa.
- **Mikail:** tinjau kontrak dan migrasi sebelum merge/deploy. Driver rating
  agregat pada modul Rute belum dihitung ulang dari tabel penilaian ini.

## 5. Menjalankan alur lokal

Ikuti `server/README.md` untuk server lokal dan database. Jalankan migrasi,
lalu DatabaseSeeder. Untuk menguji modul ini tanpa menunggu booking:

```sh
php artisan db:seed --class=ReputationDemoSeeder
```

Seeder ini hanya berjalan pada `local` atau `testing`, tidak dipanggil secara
otomatis, dan tidak mengubah trip/rating yang sudah ada. Ia membuat satu trip
terjadwal untuk penumpang pertama. Masuk sebagai penumpang tersebut di aplikasi,
selesaikan trip melalui panel admin lokal, kemudian buka Profil → Penilaian.
Untuk HP fisik, gunakan IP LAN laptop sebagai API_BASE_URL sesuai panduan
backend Flutter; `localhost` pada HP menunjuk HP itu sendiri.

```sh
flutter run --dart-define=API_BASE_URL=http://IP-LAPTOP:8000/api/v1
flutter analyze --no-pub
flutter test --no-pub
php artisan test
```

Jangan menjalankan seeder pengujian pada VPS. Tidak ada perubahan VPS yang
dilakukan dalam pekerjaan ini. File `.env`, akun pribadi, panduan belajar,
dan berkas Firebase dari checkout lama tidak disertakan.

## 6. Hasil pemeriksaan lokal

- Analyzer: tidak ada issue.
- Pemeriksaan ulang 11 Desember 2026: seluruh suite Flutter, 225 tes lulus,
  termasuk alur rating langsung dari Profil dan tampilan terbaru.
- Laravel: 25 tes lulus, 172 assertion menggunakan SQLite sementara.
  Meliputi akses trip sendiri, penolakan akun lain, validasi bintang/komentar,
  rating duplikat, trip belum selesai, rekap, aksi panel admin, registrasi
  perangkat berulang, dan penghapusan registrasi saat logout.
- Gambar acuan Profil, Penilaian, formulir, dan hasil rating diperiksa.
- Build APK baru, uji HP, MySQL produksi, koneksi ke VPS, serta pengiriman
  notifikasi belum diverifikasi. Hasil tes lokal tidak menggantikan uji tersebut.
