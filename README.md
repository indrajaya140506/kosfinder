# KosFinder

## Informasi Aplikasi

| Informasi | Keterangan |
|---|---|
| Nama aplikasi | KosFinder |
| Nama file APK | `app-release.apk` |
| Versi | 0.1.0 |
| Platform | Android |
| Kegunaan | Membantu Seeker mencari kos dan membantu Owner mengelola informasi kos miliknya. |
| Pengembang | Komang Indrajaya Darmawiguna |
| NIM | 2455011001 |
| Program studi | Teknologi Rekayasa Perangkat Lunak |

## Fitur Utama

| Pengguna | Fitur |
|---|---|
| Seeker | Melihat daftar kos aktif tanpa login, mencari dan memfilter kos, melihat detail/status/jumlah kamar, melihat hingga 5 foto, serta menghubungi Owner melalui telepon atau WhatsApp. |
| Owner | Mendaftar dan masuk sebagai Owner, menambah/mengubah/mengarsipkan kos miliknya, mengelola jumlah kamar dan status, serta mengunggah foto. |

## Teknologi

| Teknologi | Kegunaan |
|---|---|
| Flutter | Aplikasi Android |
| Provider | State management |
| Supabase | Autentikasi, database, dan penyimpanan foto |

## Persiapan

Siapkan Flutter SDK sesuai batas versi di `pubspec.yaml`, Android SDK, dan project Supabase. Terapkan migrasi `supabase/migrations/001_init.sql` pada project Supabase sebelum memakai fitur backend.

Buat file `.env` lokal berformat JSON:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<anon-or-publishable-key>"
}
```

Ganti placeholder hanya di file lokal. Gunakan anon/publishable key; jangan gunakan `service_role` key. File `.env` diabaikan Git dan tidak boleh dimasukkan ke repository.

## Menjalankan Aplikasi

Jalankan perintah berikut dari root repository:

```powershell
flutter pub get
flutter run --dart-define-from-file=.env
```

## Pengujian

```powershell
flutter analyze
flutter test
```

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | Lulus, tidak ada masalah. |
| `flutter test` | Lulus, 58 test. |
| Uji perangkat Android | Belum dilakukan; perangkat/emulator Android tidak tersedia. |
| Verifikasi RLS Supabase aktif | Belum dilakukan. |

Rencana skenario untuk seluruh acceptance criteria, termasuk hasil kosong, tanpa internet, input tidak valid, dan percobaan lintas pemilik, tersedia di [docs/test-plan.md](docs/test-plan.md).

## Build APK Release

```powershell
flutter build apk --release --dart-define-from-file=.env
```

APK dibuat di `build/app/outputs/flutter-apk/app-release.apk` dan tidak boleh di-commit. Konfigurasi saat ini memakai debug key untuk signing APK release, sehingga hanya sesuai untuk pengujian/internal. Siapkan signing key privat sebelum distribusi publik atau Google Play.

## Batasan Versi 1

| Area | Batasan |
|---|---|
| Platform | Saat ini ditujukan untuk Android. |
| Koneksi | Fitur backend memerlukan internet dan konfigurasi Supabase; belum ada mode offline. |
| Fitur yang belum tersedia | Admin/moderasi, peta/GPS, favorit, chat internal, booking, dan pembayaran online. |
| Email | Konfirmasi email dan batas pengirimannya bergantung pada konfigurasi serta limit provider Supabase. |
| Publikasi | Application ID masih `com.example.kosfinder`; ganti dengan ID unik dan siapkan signing key sebelum publikasi. |
