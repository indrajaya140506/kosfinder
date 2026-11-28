# KosFinder

Aplikasi Flutter untuk membantu Seeker mencari kos dan Owner mengelola informasi kos.

## Cara menjalankan

Pastikan Flutter sudah terpasang, lalu jalankan dari root repository:

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://example-project.supabase.co --dart-define=SUPABASE_ANON_KEY=example-anon-key-not-real
```

Nilai `https://example-project.supabase.co` dan `example-anon-key-not-real` di atas hanya contoh palsu. Ganti nilainya saat menjalankan dengan URL project Supabase dan anon/publishable key milik Anda. Aplikasi membaca keduanya melalui `--dart-define`; jangan menulis kredensial asli ke kode atau repository, dan jangan gunakan `service_role` key di aplikasi.

Jika menjalankan dari VS Code, pilih konfigurasi **KosFinder (Supabase lokal)** di panel **Run and Debug**, lalu mulai dengan F5. Konfigurasi ini meneruskan `--dart-define-from-file=.env`; pastikan file `.env` lokal tersedia. File tersebut diabaikan Git.

Untuk membuat APK release, gunakan perintah yang sama dengan target build:

```powershell
flutter build apk --release --dart-define=SUPABASE_URL=https://example-project.supabase.co --dart-define=SUPABASE_ANON_KEY=example-anon-key-not-real
```
