# Autentikasi bersama (FR-17) — pemilik: Mikail

Login lewat `AuthRepository`: versi server (`RemoteAuthRepository`: `POST /auth/register`, `POST /auth/login`, `GET /me`, `POST /auth/logout`, token di `TokenStore`) dipakai bila `API_BASE_URL` diisi; selain itu versi lokal (nama dari email, bukan autentikasi). Sesi tersimpan dipulihkan saat Login dibuka. Token ditolak server (401) → token dihapus dan aplikasi kembali ke Login. Keluar ada di menu ⋮ tab Profil.

"Masuk cepat (Dev)" hanya di build debug (dengan server: isi `--dart-define=DEV_EMAIL=... --dart-define=DEV_PASSWORD=...`). Pendaftaran (`RegisterScreen`, `/daftar`) hanya menerima email `@student.unand.ac.id` dan langsung masuk; kepemilikan emailnya belum diverifikasi lewat kode. Lupa password dibantu admin di menu Penumpang. Token tersimpan terenkripsi (`SecureTokenStore`). Jangan menyimpan password atau membuat akses driver.
