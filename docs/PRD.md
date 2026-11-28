# Product Requirements Document (PRD) — KosFinder (Versi 1)

## 1. Masalah dan Tujuan Terukur
**Masalah:** Seeker kesulitan mencari dan membandingkan kos berdasarkan lokasi, harga, dan fasilitas karena informasi tidak terpusat; Owner kesulitan mempromosikan dan memperbarui info kosnya.

**Tujuan Terukur (Versi 1):**
- Seeker dapat mencari, memfilter, dan membuka detail kos hingga tombol WhatsApp Owner dalam **≤ 3 langkah (< 30 detik)**.
- Owner dapat menambah, mengubah, atau mengarsipkan data kos dalam **≤ 2 menit** dengan pembaruan langsung tayang.
- **100%** permintaan ubah/hapus kos oleh akun selain pemiliknya ditolak oleh kontrol akses basis data.

## 2. Pengguna
- **Seeker (Pencari Kos):** Dapat melihat daftar, mencari, memfilter, dan melihat detail kos tanpa login; login dipakai untuk fitur berbasis akun.
- **Owner (Pemilik Kos):** Wajib registrasi dan login untuk mengelola (CRUD) data kos miliknya sendiri.
- **Aturan Akun:** Satu akun memilih **satu peran tetap** (`Seeker` atau `Owner`) saat registrasi. Versi 1 **tanpa peran Admin**.

## 3. Scope Versi 1
**Masuk (In-Scope):**
- Aplikasi **Android** (**Flutter** + **Supabase** Auth, Database, dan Storage).
- Registrasi dan login peran tetap (`Seeker` / `Owner`).
- Jelajah daftar kos, pencarian teks (kota, kecamatan, alamat), filter (area tersedia, harga bulanan, jenis `Putra`/`Putri`/`Campur`, fasilitas).
- Halaman detail kos: nama, jenis, harga/bulan, alamat, deskripsi, fasilitas, jumlah kamar tersedia, status (`Tersedia`/`Penuh`), maks **5 foto**, nomor telepon Owner, dan tombol **WhatsApp**.
- CRUD kos milik sendiri oleh Owner (langsung tayang tanpa moderasi) dengan status `Tersedia`, `Penuh`, `Nonaktif`, serta *soft delete* (arsip).

**Tidak Masuk (Out-of-Scope):**
- Peran Admin & moderasi; multi-tipe kamar beda harga dalam satu kos; favorit/simpan kos; peta interaktif & GPS; chat realtime internal; booking otomatis; pembayaran online.

## 4. Non-Functional Requirements (NFR)
- **Keamanan:** Kebijakan RLS Supabase membatasi operasi tulis/arsip kos dan unggah/hapus foto hanya untuk `Owner` pemilik (`owner_id = auth.uid()`); akses lintas pemilik ditolak.
- **Keandalan:** Saat koneksi gagal, aplikasi tidak *crash*, menampilkan pesan error + tombol coba ulang (*retry*), dan mencegah data ganda.
- **Kemudahan Pakai:** Form memvalidasi kolom wajib sebelum kirim; label status `Tersedia`/`Penuh` tampil jelas pada daftar dan detail.
- **Performa:** Daftar awal dan hasil filter dimuat **≤ 3 detik** pada koneksi 4G normal; ukuran foto dibatasi/dikompresi sebelum diunggah.
- **Privasi:** Rahasia/kredensial tidak masuk repositori (`.env` diabaikan Git); password dienkripsi Supabase Auth; kos `Nonaktif` dan ter-*soft-delete* tidak tampil ke publik.

## 5. User Stories
- **US01:** Sebagai Seeker, saya ingin melihat daftar kos aktif tanpa login, agar saya bisa langsung menelusuri pilihan kos.
- **US02:** Sebagai Seeker, saya ingin mencari dan memfilter kos berdasarkan teks lokasi, area, harga, jenis, dan fasilitas, agar saya menemukan kos yang sesuai.
- **US03:** Sebagai Seeker, saya ingin melihat detail kos lengkap beserta foto, status, nomor telepon, dan tombol WhatsApp Owner, agar saya dapat menghubungi pemilik.
- **US04:** Sebagai Pengguna, saya ingin mendaftar dengan satu peran tetap (`Seeker`/`Owner`) dan login, agar akses aplikasi sesuai peran saya.
- **US05:** Sebagai Owner, saya ingin menambah kos baru dengan atribut wajib dan maks 5 foto, agar kos langsung terpromosikan.
- **US06:** Sebagai Owner, saya ingin mengubah informasi, jumlah kamar, dan status (`Tersedia`/`Penuh`/`Nonaktif`) kos milik saya, agar data selalu akurat.
- **US07:** Sebagai Owner, saya ingin mengarsipkan (*soft delete*) kos milik saya, agar kos tidak lagi tampil ke Seeker tanpa menghapus riwayat data.

## 6. Acceptance Criteria
- **US01-AC1:** Given ada kos berstatus `Tersedia`, `Penuh`, dan `Nonaktif`, When Seeker membuka beranda tanpa login, Then kos `Tersedia` dan `Penuh` (berlabel `Penuh`) tampil, sedangkan `Nonaktif` dan ter-*soft-delete* disembunyikan.
- **US01-AC2:** Given belum ada kos aktif atau koneksi gagal, When Seeker membuka beranda, Then tampil kondisi kosong (*empty state*) atau pesan error dengan tombol coba ulang.
- **US02-AC1:** Given variasi kos aktif tersedia, When Seeker mengetik kata kunci lokasi atau memilih filter area/harga/jenis/fasilitas, Then hanya kos aktif yang memenuhi semua kriteria yang tampil.
- **US02-AC2:** Given tidak ada kos yang cocok atau koneksi terputus saat mencari, When pencarian selesai, Then tampil pesan data kosong atau pesan gagal koneksi dengan tombol coba ulang.
- **US03-AC1:** Given Seeker memilih satu kos aktif, When halaman detail terbuka, Then seluruh atribut wajib, maks 5 foto, status, nomor telepon, dan tombol WhatsApp Owner tampil dan mengarah ke WhatsApp.
- **US03-AC2:** Given kos baru dinonaktifkan/diarsipkan atau koneksi gagal saat membuka detail, When halaman detail dimuat, Then aplikasi tidak *crash* dan menampilkan pesan tidak tersedia/error dengan opsi kembali atau coba ulang.
- **US04-AC1:** Given pengguna baru mendaftar memilih peran `Seeker` atau `Owner` lalu login, When autentikasi berhasil, Then akun tersimpan dengan satu peran tetap dan mendapat menu sesuai perannya.
- **US04-AC2:** Given input email/password kosong atau jaringan gagal saat daftar/login, When tombol kirim ditekan, Then form menolak input kosong atau menampilkan pesan gagal koneksi tanpa membuat sesi.
- **US04-AC3:** Given email belum terkonfirmasi, When pengguna gagal login, Then aplikasi menjelaskan bahwa email perlu diverifikasi dan menyediakan cara meminta ulang email konfirmasi.
- **US05-AC1:** Given Owner login, When Owner mengisi seluruh atribut wajib dan mengunggah hingga 5 foto lalu simpan, Then kos tersimpan di Supabase, foto di Storage, dan langsung tampil di daftar Seeker.
- **US05-AC2:** Given ada atribut wajib kosong, foto > 5, atau koneksi gagal saat simpan, When Owner menekan simpan, Then tampil pesan validasi atau error jaringan tanpa menyimpan data parsial.
- **US06-AC1:** Given Owner membuka kos miliknya, When Owner mengubah data, jumlah kamar, atau status (`Tersedia`/`Penuh`/`Nonaktif`), Then perubahan langsung terlihat oleh Seeker (`Nonaktif` langsung tersembunyi).
- **US06-AC2:** Given Owner belum punya kos atau koneksi gagal saat memperbarui, When daftar kos Owner dimuat atau simpan ditekan, Then tampil kondisi kosong atau pesan error tanpa menimpa data lama.
- **US06-AC3:** Given Owner A mencoba mengubah data/foto kos milik Owner B, When permintaan dikirim ke Supabase, Then RLS menolak permintaan dan data kos Owner B tidak berubah.
- **US07-AC1:** Given Owner memilih hapus pada kos miliknya dan konfirmasi, When aksi selesai, Then penanda *soft delete* aktif, kos hilang dari tampilan Seeker/Owner aktif, dan record tetap ada di basis data.
- **US07-AC2:** Given Owner A mencoba menghapus kos milik Owner B atau koneksi gagal saat Owner menghapus kosnya, When aksi dikirim, Then permintaan lintas pemilik ditolak RLS atau tampil error koneksi tanpa mengubah status arsip.

## Pertanyaan Terbuka (Hal yang Masih Ambigu)
1. **Akses Kontak Seeker Tamu:** Karena favorit, chat, dan booking belum ada di versi 1, apakah Seeker tamu (tanpa login) boleh langsung melihat nomor telepon & menekan tombol WhatsApp Owner, atau tindakan itu mewajibkan Seeker login (atau login Seeker hanya untuk profil)?
2. **Otomatisasi Status vs Jumlah Kamar:** Apakah status `Tersedia`/`Penuh` berubah otomatis berdasarkan `jumlah kamar tersedia` (`0` = `Penuh`, `> 0` = `Tersedia`), atau diatur manual oleh Owner?
3. **Minimal Foto & Input Area:** Apakah unggah foto wajib minimal 1 foto (`1–5`) atau opsional (`0–5`), serta apakah input kota/kecamatan oleh Owner berupa teks bebas atau pilihan daftar wilayah baku?
