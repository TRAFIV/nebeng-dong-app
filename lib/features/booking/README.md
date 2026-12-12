# Modul 2 — Pemesanan & Koordinasi (Taris)

Pemilik: Taris Rafivdean (`FR-05`–`FR-08`).

## Cakupan
- **Kontrak API:** `docs/api/kontrak-api.md` bagian `4.2 Pesanan (Taris)`.
- **Layar:**
  - `PesananSayaScreen`: daftar pesanan aktif & riwayat, tarik untuk muat ulang (`RefreshIndicator`), state loading/kosong/error (Si Titik).
  - `AjukanTebenganScreen`: ringkasan tebengan ringkas, pilih tanggal berangkat (maks. 7 hari ke depan sesuai `schedule_days`), pemilih pin titik jemput (`LocationPickerScreen`), form titik jemput & catatan.
  - `DetailPesananScreen`: status terkini, rute `RouteLocationSummary`, rincian titik jemput/ongkos/catatan, linimasa (`-` bila belum terjadi), aksi pembatalan (bottom sheet), serta tombol "Lihat ongkos" (`cost_share_id`) dan "Nilai pengemudi" (`trip_id`) saat perjalanan selesai.
- **Data & DI:** `BookingRepository`, `LocalBookingRepository` (data latihan), `RemoteBookingRepository` + `booking_json.dart` (`GET/POST /bookings`, `POST /bookings/{id}/cancel`), otomatis dipilih di `BookingRepositoryProvider` berdasarkan `ApiClientScope`.
- **Server (`server/`):** migrasi `bookings`, model `Booking`, `Ride::seatsLeftOn($date)`, `Api/BookingController`, `BookingResource`, panel admin Filament `BookingResource` (Terima/Tolak dengan cek kuota atomik & `PushNotifier`).
