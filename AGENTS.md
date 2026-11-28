# AGENTS.md — Aturan Kerja Agen AI untuk Proyek KosFinder

Dokumen ini menjadi pedoman wajib bagi agen AI saat membaca, merencanakan, dan mengerjakan perubahan pada repositori **KosFinder**.

## 1. Konteks Proyek dan Dokumen Acuan
- **Proyek:** **KosFinder** — aplikasi Android untuk membantu **Seeker** mencari/membandingkan tempat kos dan membantu **Owner** mempromosikan serta mengelola informasi kosnya.
- **Dokumen acuan utama** (baca sebelum mengerjakan task):
  - `docs/PRD.md` — kebutuhan produk, scope versi 1, NFR, user story, dan acceptance criteria.
  - `docs/ARCHITECTURE.md` — arsitektur sistem, struktur folder, skema data, dan alur teknis.
  - `docs/TASKS.md` — daftar task bertahap beserta ID dan kriterianya.

## 2. Cara Kerja
- Kerjakan **satu task per permintaan**.
- **Jangan mengubah file di luar lingkup task** yang sedang dikerjakan.
- **Rencanakan terlebih dahulu** dan minta konfirmasi sebelum melakukan perubahan besar atau menyentuh banyak bagian sistem.
- **Pilih solusi paling sederhana** yang jelas, mudah dirawat, dan sesuai kebutuhan versi 1.
- **Jangan menambah package/dependensi baru** ke `pubspec.yaml` tanpa persetujuan eksplisit pengguna.

## 3. Teknologi
- **Frontend / Mobile:** Flutter (target utama Android).
- **State Management:** Provider.
- **Backend:** Supabase (Auth, PostgreSQL Database, Storage).

## 4. Keamanan
- **Tidak ada key atau password di kode:** jangan pernah menyimpan API key, token, atau kredensial secara langsung di kode sumber (simpan konfigurasi sensitif di `.env` yang diabaikan Git).
- **`service_role` key tidak pernah dipakai di aplikasi** klien Flutter.
- **Hak akses ditegakkan dengan Row Level Security (RLS)** di Supabase (misalnya membatasi CRUD dan Storage kos hanya untuk pemiliknya).

## 5. Aturan Git
- **Satu task, satu commit.**
- Pesan commit **wajib menyebut ID task** (contoh: `T01: Inisialisasi struktur proyek`).

## 6. Definition of Done (DoD)
Sebuah task implementasi dinyatakan selesai hanya jika seluruh syarat berikut terpenuhi:
1. `flutter analyze` bersih (tanpa error maupun masalah baru).
2. `flutter test` lulus.
3. Aplikasi berhasil dijalankan dan diverifikasi di device atau emulator yang tersedia.
4. Agen melaporkan hasil pengujian secara jujur, termasuk menyebutkan **apa yang belum diuji**.

## 7. Ketentuan Halaman About
- Halaman **About** pada aplikasi wajib menampilkan identitas pembuat berikut:
  `2455011001 - Komang Indrajaya Darmawiguna`
