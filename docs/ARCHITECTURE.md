# Architecture Document — KosFinder (Versi 1)

Dokumen ini merancang arsitektur paling sederhana untuk memenuhi [PRD.md](PRD.md) dan aturan pada [AGENTS.md](../AGENTS.md).

## 1. Komponen Aplikasi (Pola Screen - Provider - Repository - Supabase)
Alur data satu arah: **Screen** merender UI & menangkap aksi → **Provider** (`ChangeNotifier`) mengelola state (`loading`, `data`, `error`) → **Repository** memanggil klien **Supabase**.

- **Config & Models:**
  - `AppConfig` membaca konfigurasi `--dart-define` (`US01`–`US07`).
  - `UserProfile` (`US04`) dan `KosModel` (`US01`–`US03`, `US05`–`US07`) memetakan baris JSON Supabase.
- **Repositories:**
  - `AuthRepository`: Registrasi, login, kirim ulang konfirmasi email, logout, dan baca profil/peran pada Supabase Auth & `profiles` (`US04`).
  - `KosRepository`: Query daftar/filter/detail kos publik (`US01`–`US03`), serta CRUD, *soft delete*, dan unggah/hapus foto ke Supabase Storage (`US05`–`US07`).
- **Providers (`Provider`):**
  - `AuthProvider`: State sesi aktif dan peran tetap `seeker`/`owner` (`US04`–`US07`).
  - `KosListProvider`: State daftar kos aktif, kata kunci pencarian, filter, dan detail kos (`US01`–`US03`).
  - `OwnerKosProvider`: State daftar kos milik Owner, simpan tambah/ubah, unggah maks 5 foto, dan *soft delete* (`US05`–`US07`).
- **Screens:**
  - `KosListScreen` (`US01`, `US02`), `KosDetailScreen` (`US03`), `AuthScreen` (`US04`), `OwnerDashboardScreen` (`US05`–`US07`), `KosFormScreen` (`US05`, `US06`), dan `AboutScreen` (ketentuan `AGENTS.md`).

## 2. Daftar Layar dan Alur Navigasi
1. **`KosListScreen` (Beranda awal):** Dibuka langsung oleh Seeker tanpa login. Menyediakan daftar kos aktif (`Tersedia`/`Penuh`), kolom cari, filter, tombol ke `AuthScreen` (atau `OwnerDashboardScreen` jika Owner sudah login), serta tombol ke `AboutScreen`.
2. **`KosDetailScreen`:** Dibuka saat mengetuk kartu kos dari `KosListScreen`; menampilkan foto, info wajib, status, nomor telepon, dan tombol WhatsApp.
3. **`AuthScreen`:** Tab/mode Login dan Register (pilih peran tetap `Seeker` atau `Owner`), serta opsi kirim ulang konfirmasi email saat login. Setelah login, `Owner` diarahkan ke `OwnerDashboardScreen`, sedangkan `Seeker` kembali ke `KosListScreen`.
4. **`OwnerDashboardScreen`:** Menampilkan seluruh kos milik Owner (termasuk `Nonaktif`), tombol tambah (`KosFormScreen`), edit (`KosFormScreen`), dan arsipkan (*soft delete*).
5. **`KosFormScreen`:** Form tambah/ubah kos dan pemilih hingga 5 foto.
6. **`AboutScreen`:** Menampilkan versi aplikasi dan identitas pembuat (`2455011001 - Komang Indrajaya Darmawiguna`).

```text
KosListScreen ──▶ KosDetailScreen
      │
      ├──▶ AboutScreen
      └──▶ AuthScreen ──(Owner)──▶ OwnerDashboardScreen ──▶ KosFormScreen
```

## 3. Rencana Database & Aturan Akses (Supabase + RLS)
Skema lengkap tersedia di `supabase/migrations/001_init.sql`.

- **Tabel `profiles`** (relasi 1-ke-1 dengan `auth.users.id`):
  - Kolom: `id` (`uuid`, PK, FK → `auth.users`), `full_name` (`text`), `role` (`text`: `'seeker'` | `'owner'`), `phone` (`text`), `created_at` (`timestamptz`).
  - Akses: Dibuat otomatis oleh trigger saat user mendaftar. User hanya bisa **melihat** dan **mengubah** profil miliknya sendiri tanpa mengubah `role`; **hapus** dilarang.
- **Tabel `kos`** (relasi N-ke-1 ke `profiles.id` melalui `owner_id`):
  - Kolom: `id` (`uuid`, PK), `owner_id` (`uuid`, FK → `profiles.id`), `name` (`text`), `type` (`text`: `'putra'` | `'putri'` | `'campur'`), `monthly_price` (`integer`, > 0), `city` (`text`), `district` (`text`), `address` (`text`), `description` (`text`), `facilities` (`text[]`), `contact_phone` (`text`), `available_rooms` (`integer`, ≥ 0), `status` (`text`: `'tersedia'` | `'penuh'` | `'nonaktif'`), `photo_urls` (`text[]`, maks 5), `deleted_at` (`timestamptz`, null = aktif), `created_at`, `updated_at`.
  - Akses (RLS):
    - **Melihat (`SELECT`):** Publik/Seeker dapat melihat baris dengan `deleted_at IS NULL AND status IN ('tersedia', 'penuh')`. Owner dapat melihat seluruh kos miliknya yang `deleted_at IS NULL` (termasuk `nonaktif`).
    - **Menambah (`INSERT`):** Hanya user terautentikasi berperanan `'owner'` dengan `owner_id = auth.uid()`.
    - **Mengubah & Soft Delete (`UPDATE`):** Hanya `'owner'` pemilik baris (`auth.uid() = owner_id AND deleted_at IS NULL`); perubahan milik orang lain ditolak RLS.
    - **Menghapus Permanen (`DELETE`):** Tidak diizinkan (gunakan pengisian `deleted_at`).
- **Storage Bucket `kos-photos`:**
  - Format path: `<owner_id>/<kos_id>/<filename>`.
  - Akses: Publik dapat **melihat**; hanya `'owner'` terautentikasi yang dapat **menambah/mengubah/menghapus** di folder `auth.uid()`.

## 4. Konfigurasi Aplikasi (`--dart-define`)
URL dan `anon key` Supabase tidak pernah ditulis di kode sumber (`service_role` key tidak pernah dipakai di klien). Keduanya dibaca melalui `String.fromEnvironment`:
```dart
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
}
```
Contoh menjalankan secara lokal (dengan `.env` diabaikan Git):
`flutter run --dart-define-from-file=.env` atau `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.

## 5. Cara Rilis (Build APK & GitHub Release)
1. Pastikan `flutter analyze` bersih dan `flutter test` lulus.
2. Build APK rilis Android:
   `flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
3. Output APK berada di `build/app/outputs/flutter-apk/app-release.apk`.
4. Buat tag versi (mis. `v1.0.0`) lalu unggah `app-release.apk` pada menu **GitHub Releases** repositori proyek.

## 6. Daftar Package yang Dibutuhkan
*(Belum ditambahkan ke `pubspec.yaml`; menunggu persetujuan pengguna sebelum implementasi).*
- `provider`: State management pola Screen–Provider–Repository (`US01`–`US07`).
- `supabase_flutter`: Integrasi Supabase Auth, PostgreSQL + RLS, dan Storage (`US01`–`US07`).
- `image_picker`: Memilih foto kos dari galeri/kamera Android hingga maks 5 foto (`US05`, `US06`).
- `url_launcher`: Membuka WhatsApp (`wa.me`) dan dialer telepon dari detail kos (`US03`).
