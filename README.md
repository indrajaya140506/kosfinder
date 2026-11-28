# KosFinder

KosFinder adalah aplikasi Android berbasis Flutter yang membantu Seeker menemukan kos dan membantu Owner mengelola informasi kosnya. Versi rilis ini adalah **0.1.0** dan menggunakan Supabase untuk autentikasi, database, serta penyimpanan foto.

## Fitur versi 1

- Jelajahi daftar kos aktif tanpa login, cari berdasarkan lokasi, dan filter berdasarkan area, harga, jenis, serta fasilitas.
- Lihat detail kos, status dan jumlah kamar, foto (maksimal 5), nomor telepon, serta tautan WhatsApp Owner.
- Daftar dan masuk sebagai Seeker atau Owner.
- Owner dapat menambah, mengubah, dan mengarsipkan kos miliknya, termasuk mengelola ketersediaan kamar.

## Persiapan

Pasang Flutter SDK yang memenuhi batas versi di `pubspec.yaml`, Android SDK untuk build APK, dan siapkan project Supabase. Terapkan migrasi `supabase/migrations/001_init.sql` pada project Supabase sebelum menjalankan fitur yang memerlukan backend.

Buat file `.env` lokal berformat JSON dengan `SUPABASE_URL` dan `SUPABASE_ANON_KEY`:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<anon-or-publishable-key>"
}
```

Ganti placeholder hanya di file lokal. Gunakan anon/publishable key saja; **jangan** gunakan `service_role` key. File `.env` diabaikan Git dan tidak boleh dimasukkan ke repository.

## Menjalankan aplikasi

Jalankan dari root repository:

```powershell
flutter pub get
flutter run --dart-define-from-file=.env
```

## Build APK

Jalankan pemeriksaan dan build:

```powershell
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=.env
```

APK berada di `build/app/outputs/flutter-apk/app-release.apk` dan tidak boleh di-commit ke repository. Saat ini konfigurasi Gradle menandatangani build release dengan debug key, sehingga APK hanya untuk uji/internal; siapkan signing key privat sebelum distribusi publik atau Google Play. Application ID Android masih `com.example.kosfinder` dan perlu diganti menjadi ID unik sebelum publikasi.

## Batasan versi 1

- Target saat ini Android dan penggunaan fitur backend memerlukan koneksi internet serta konfigurasi Supabase.
- Belum ada mode offline, peran Admin/moderasi, peta/GPS, favorit, chat internal, booking, atau pembayaran online.
- Email konfirmasi dan batas pengiriman email bergantung pada konfigurasi serta limit provider Supabase.

## Pengujian

Rencana skenario untuk seluruh acceptance criteria, termasuk hasil kosong, tanpa internet, input tidak valid, dan percobaan lintas pemilik, tersedia di [docs/test-plan.md](docs/test-plan.md). Hasil nyata per skenario manual hanya diisi setelah skenario tersebut dijalankan.

Hasil pemeriksaan otomatis dan build rilis terbaru dicatat di bawah:

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | Lulus, tidak ada masalah. |
| `flutter test` | Lulus, 58 test. |
| `flutter build apk --release --dart-define-from-file=.env` | Lulus; APK 50,3 MB dibuat dengan konfigurasi signing debug untuk pengujian/internal. |

Pengujian pada perangkat/emulator dan verifikasi RLS pada project Supabase aktif belum dilakukan.
