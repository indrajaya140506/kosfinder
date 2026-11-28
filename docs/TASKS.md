# Daftar Task Implementasi — KosFinder (Vertical Slice)

Disusun berdasarkan [PRD.md](PRD.md) dan [ARCHITECTURE.md](ARCHITECTURE.md), dengan aturan eksekusi pada [AGENTS.md](../AGENTS.md). Setiap akhir slice menghasilkan aplikasi Android yang dapat dijalankan, dan setiap task selesai wajib memenuhi DoD (`flutter analyze` bersih, `flutter test` lulus, diuji di device/emulator, serta satu commit dengan ID task).

---

## Slice 1 — Daftar dan Detail Kos (Aplikasi Dapat Dijalankan)

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T01** | Setup `AppConfig` (`--dart-define`), inisialisasi Supabase & Provider, tambah package dasar (`provider`, `supabase_flutter`, `url_launcher` setelah disetujui), dan buat `AboutScreen`. | `US01` (fondasi), `AGENTS.md` §7 | `pubspec.yaml`, `lib/config/app_config.dart`, `lib/main.dart`, `lib/screens/about_screen.dart`, `test/widget_test.dart` | `flutter analyze`, `flutter test`, jalankan di emulator dengan `--dart-define` lalu buka `AboutScreen` pastikan tampil `2455011001 - Komang Indrajaya Darmawiguna`. | `TODO` |
| **T02** | Buat `KosModel`, `KosRepository` (query daftar kos aktif), `KosListProvider`, dan `KosListScreen` (tampil status `Tersedia`/`Penuh`, sembunyikan `Nonaktif`, empty state, error + retry). | `US01`, `US01-AC1`, `US01-AC2` | `lib/models/kos_model.dart`, `lib/repositories/kos_repository.dart`, `lib/providers/kos_list_provider.dart`, `lib/screens/kos_list_screen.dart`, `lib/main.dart`, `test/kos_list_test.dart` | `flutter analyze`, `flutter test` (uji model & state kosong/error), jalankan di emulator lalu cek daftar kos aktif tampil tanpa login. | `TODO` |
| **T03** | Buat `KosDetailScreen` menampilkan seluruh atribut wajib, galeri maks 5 foto, label status, nomor telepon, tombol WhatsApp (`url_launcher`), dan penanganan kos nonaktif/koneksi gagal. | `US03`, `US03-AC1`, `US03-AC2` | `lib/repositories/kos_repository.dart`, `lib/providers/kos_list_provider.dart`, `lib/screens/kos_detail_screen.dart`, `lib/screens/kos_list_screen.dart`, `test/kos_detail_test.dart` | `flutter analyze`, `flutter test`, jalankan di emulator lalu ketuk kartu kos untuk cek detail, galeri foto, kondisi error, dan tombol WhatsApp. | `TODO` |

---

## Slice 2 — Pencarian dan Filter (Aplikasi Dapat Dijalankan)

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T04** | Tambah query pencarian teks (kota, kecamatan, alamat) dan filter (area tersedia, harga maks, jenis `Putra`/`Putri`/`Campur`, fasilitas) di `KosRepository` dan `KosListProvider`. | `US02`, `US02-AC1`, `US02-AC2` | `lib/repositories/kos_repository.dart`, `lib/providers/kos_list_provider.dart`, `test/kos_filter_test.dart` | `flutter analyze`, `flutter test` (uji kombinasi filter, hasil kosong, dan error koneksi). | `TODO` |
| **T05** | Tambah kolom pencarian dan panel/bottom-sheet filter pada `KosListScreen` beserta tampilan "Kos tidak ditemukan" dan tombol coba ulang saat gagal koneksi. | `US02`, `US02-AC1`, `US02-AC2` | `lib/screens/kos_list_screen.dart`, `test/kos_filter_widget_test.dart` | `flutter analyze`, `flutter test`, jalankan di emulator lalu uji cari kata kunci, terapkan filter, dan cek tampilan hasil kosong. | `TODO` |

---

## Slice 3 — Login Pemilik (Aplikasi Dapat Dijalankan)

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T06** | Buat `UserProfile`, `AuthRepository`, dan `AuthProvider` untuk registrasi (satu peran tetap `seeker`/`owner`), login, logout, dan muat sesi/peran dari Supabase Auth & `profiles`. | `US04`, `US04-AC1`, `US04-AC2` | `lib/models/user_profile.dart`, `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `lib/main.dart`, `test/auth_provider_test.dart` | `flutter analyze`, `flutter test` (uji validasi input kosong, penyimpanan peran tetap, dan gagal koneksi). | `TODO` |
| **T07** | Buat `AuthScreen` (Login & Register pilih peran `Seeker`/`Owner`), tambahkan akses dari `KosListScreen`, dan arahkan `Owner` yang login ke kerangka `OwnerDashboardScreen`. | `US04`, `US04-AC1`, `US04-AC2` | `lib/screens/auth_screen.dart`, `lib/screens/owner_dashboard_screen.dart`, `lib/screens/kos_list_screen.dart`, `lib/main.dart`, `test/auth_screen_test.dart` | `flutter analyze`, `flutter test`, jalankan di emulator lalu uji daftar `Seeker`/`Owner`, login, validasi kolom kosong, dan navigasi sesuai peran. | `TODO` |

---

## Slice 4 — Tambah, Ubah, Hapus Kos Milik Sendiri (Aplikasi Dapat Dijalankan)

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T08** | Tambah `image_picker` (setelah disetujui), lalu implementasikan `fetchMyKos`, `createKos`, `updateKos`, `softDeleteKos`, serta unggah/hapus foto ke bucket `kos-photos` (maks 5) di `KosRepository` & `OwnerKosProvider`. | `US05`, `US06`, `US07`, `US05-AC1`, `US05-AC2`, `US06-AC1`, `US06-AC3`, `US07-AC1`, `US07-AC2` | `pubspec.yaml`, `lib/repositories/kos_repository.dart`, `lib/providers/owner_kos_provider.dart`, `lib/main.dart`, `test/owner_kos_provider_test.dart` | `flutter analyze`, `flutter test` (uji batas maks 5 foto, validasi wajib, dan penanganan error RLS/koneksi). | `TODO` |
| **T09** | Lengkapi `OwnerDashboardScreen` (daftar kos milik Owner termasuk `Nonaktif`, empty state, edit, konfirmasi *soft delete*) dan buat `KosFormScreen` (form tambah/ubah + pemilih maks 5 foto). | `US05`, `US06`, `US07`, `US05-AC1`, `US05-AC2`, `US06-AC1`, `US06-AC2`, `US06-AC3`, `US07-AC1`, `US07-AC2` | `lib/screens/owner_dashboard_screen.dart`, `lib/screens/kos_form_screen.dart`, `lib/screens/kos_list_screen.dart`, `test/kos_form_test.dart` | `flutter analyze`, `flutter test`, jalankan di emulator lalu uji tambah kos + foto, ubah status ke `Nonaktif`, *soft delete*, dan verifikasi Owner B ditolak RLS saat mencoba ubah kos Owner A. | `TODO` |

---

## Slice 5 (Bonus) — Ketersediaan Kamar (Aplikasi Dapat Dijalankan)

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T10** | Tambah pembaruan cepat `available_rooms` & sinkronisasi status `Tersedia`/`Penuh` (`0` ↔ `Penuh`) pada `OwnerKosProvider` dan `OwnerDashboardScreen`, serta tampilkan jumlah kamar tersedia secara jelas di `KosListScreen` & `KosDetailScreen`. | `US06`, `US01`, `US03`, `US06-AC1`, `US01-AC1`, `US03-AC1` | `lib/providers/owner_kos_provider.dart`, `lib/screens/owner_dashboard_screen.dart`, `lib/screens/kos_list_screen.dart`, `lib/screens/kos_detail_screen.dart`, `test/room_availability_test.dart` | `flutter analyze`, `flutter test`, jalankan di emulator lalu ubah sisa kamar dari `> 0` menjadi `0` (dan sebaliknya) di dashboard Owner dan pastikan status `Penuh`/`Tersedia` langsung terbarui di sisi Seeker. | `TODO` |

## Slice 6 — Dokumentasi Pengujian

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T11** | Dokumentasikan skenario uji seluruh AC pada PRD, termasuk skenario negatif, dan catat hasil pemeriksaan otomatis serta batas verifikasi manual. | `US01`–`US07`, seluruh AC, NFR | `docs/test-plan.md`, `README.md`, `docs/TASKS.md` | Periksa cakupan AC pada `docs/test-plan.md`, jalankan `flutter analyze` dan `flutter test`, serta laporkan hasil build dan pengujian yang belum dilakukan. | `DONE` |

## Slice 7 — Rilis Android 0.1.0

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T12** | Siapkan rilis Android 0.1.0: selaraskan versi aplikasi, lengkapi dokumentasi pengguna dan batasan, jalankan pemeriksaan/build, lalu tag dan push rilis tanpa memasukkan APK ke repository. | Seluruh versi 1 | `pubspec.yaml`, `lib/screens/about_screen.dart`, `android/app/src/main/AndroidManifest.xml`, `README.md`, `docs/TASKS.md` | `flutter analyze`, `flutter test`, build APK release, verifikasi tag dan push, pastikan file APK diabaikan Git. | `DONE` |

## Slice 8 — Dokumentasi Pengguna

| ID | Tujuan | Story & AC Terkait | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| **T13** | Rapikan README dalam format tabel dengan nama/kegunaan aplikasi dan identitas pengembang (Nama, NIM, Program Studi), serta fitur, persiapan, cara menjalankan, pengujian, dan batasan versi 1. | Informasi proyek dan ketentuan `AGENTS.md` §7 | `README.md`, `docs/TASKS.md` | Pastikan petunjuk sesuai konfigurasi project dan identitas pembuat sama dengan yang diwajibkan. | `DONE` |
