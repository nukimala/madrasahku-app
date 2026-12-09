# Panduan Sidang — Presensi Guru, Profil Guru, Edit Profil

Dokumen ini merangkum bagian yang kamu kerjakan: **presensi guru**, **halaman profil guru**, dan **edit profil guru**. Fokusnya: file apa yang perlu dipelajari, alur kerjanya, serta cara *tracing* kode saat dosen bertanya.

---

## 1. Ringkasan Fitur yang Kamu Pegang

| Fitur | Fungsi utama | Entry point |
|---|---|---|
| Presensi guru | Scan QR, validasi lokasi/waktu, konfirmasi, simpan check-in/check-out ke server | Tombol **Mulai Presensi** di `GuruHomePage` |
| Profil guru | Menampilkan identitas & data guru, menu jadwal/logout | Tab **Profil** pada navbar guru (`GuruHomePage`) |
| Edit profil guru | Mengubah data profil (form) lalu menyimpan ke server | Tombol **Edit Profil** di `ProfilGuruPage` |

---

## 2. Peta File (Wajib Dipahami)

### A. Presensi Guru

**UI (screen):**
- `lib/screens/guru/guru_home_page.dart` — beranda guru; tombol mulai presensi (`_openPresensi()`), kartu status presensi hari ini (`_teksStatusPresensi()`, `_badgeKehadiran()`), ringkasan jadwal hari ini.
- `lib/screens/guru/presensi/presensi_scan_page.dart` — halaman scan QR (kamera). **Ini yang dipanggil dari beranda**.
- `lib/screens/guru/presensi/presensi_konfirmasi_page.dart` — halaman konfirmasi: peta lokasi, jarak ke sekolah, hasil cek, aturan waktu, tombol simpan presensi.
- `lib/screens/guru/presensi/rekap_presensi_page.dart` — halaman rekap presensi guru.
- `lib/screens/guru/presensi/scan_presensi_page.dart` — file scan lain yang ada di folder presensi (perlu kamu tahu keberadaannya; yang dipakai dari `GuruHomePage` adalah `presensi_scan_page.dart`).

**Service / logic:**
- `lib/services/presensi_service.dart` — **inti logika presensi** (validasi QR, cek lokasi/GPS/geofence, aturan jam, simpan check-in/out, sinkronisasi data hari ini, ambil riwayat/rekap).
- `lib/models/presensi_model.dart` — model/tipe data: `StatusPresensi`, `JenisScan`, `ScanLog`, `PresensiHarian`, `HasilLokasi`, `HasilSimpan`.

**Pendukung:**
- `lib/services/api_client.dart` — HTTP client (base URL, header Bearer token, refresh token saat 401).
- `lib/services/auth_service.dart` — identitas guru login (`currentTeacherName`), token/sesi.
- `lib/constans/app_constants.dart` — `baseUrl` API.

### B. Profil Guru

**UI:**
- `lib/screens/guru/profile/profil_guru_page.dart` — halaman profil guru (data pribadi, data mengajar, pengaturan, tombol edit profil).
- `lib/screens/guru/guru_home_page.dart` — menampilkan `ProfilGuruPage` sebagai tab navbar.

**Pendukung:**
- `lib/services/auth_service.dart` — ambil profil (`fetchMe()`), data user (`currentTeacherName`, `currentNip`, `currentEmail`, `currentAddress`, `currentSubjectSpecialty`, `currentHomeroomClass`), logout.
- `lib/models/guru_model.dart` — model data guru (mapping JSON API <-> objek; berguna saat jelaskan struktur data guru).
- `lib/screens/guru/jadwal/jadwal_guru_page.dart` — dibuka dari menu "Jadwal Mengajar".
- `lib/screens/auth/login_page.dart` — tujuan navigasi setelah logout.

### C. Edit Profil Guru

**UI:**
- `lib/screens/guru/profile/edit_profil_guru_page.dart` — form edit profil (Nama, Email, Alamat) + validasi.
- `lib/screens/guru/profile/profil_guru_page.dart` — pemanggil form (`_editProfil()`), menerima hasil, memanggil API update.

**Pendukung:**
- `lib/services/auth_service.dart` — `updateProfile()` mengirim perubahan ke endpoint `PUT /me`.

---

## 3. Alur Kerja (Untuk Dijelaskan Saat Sidang)

### A. Alur Presensi Guru

1. Guru buka beranda (`GuruHomePage`) → tekan **Mulai Presensi**.
2. `_openPresensi()` membuka `PresensiScanPage`.
3. Kamera aktif (`mobile_scanner`, format QR) dan membaca QR.
4. Saat QR terbaca, `_proses()` menjalankan validasi:
   - QR harus cocok dengan token resmi (`PresensiService.validasiQr`).
   - Cek apakah presensi hari ini sudah lengkap (datang + pulang).
   - Cek jeda minimal antar scan (5 menit) untuk mencegah scan pulang terlalu cepat.
   - Cek lokasi (`PresensiService.cekLokasi()`).
5. `cekLokasi()`:
   - Sinkronkan aturan presensi terbaru dari server (`/attendance/today`): koordinat sekolah, radius, jam masuk/batas terlambat/jam pulang, toleransi, status mobile aktif.
   - Pastikan layanan lokasi/GPS aktif dan izin lokasi diberikan.
   - Ambil posisi GPS aktual (`Geolocator.getCurrentPosition`, akurasi tinggi).
   - Tolak jika lokasi palsu (`isMocked`) atau akurasi GPS buruk (> 50 m).
   - Hitung jarak guru ke titik sekolah (`Geolocator.distanceBetween`).
   - Valid jika jarak <= radius geofence.
6. Jika lokasi valid, aplikasi membuka `PresensiKonfirmasiPage`.
7. Halaman konfirmasi menampilkan:
   - identitas guru,
   - peta OpenStreetMap + marker sekolah + marker posisi guru + lingkaran radius,
   - status cek (lokasi, waktu/ketepatan, data),
   - aturan waktu dari admin,
   - peringatan (terlambat/di luar lokasi/jendela belum dibuka/status non-hadir).
8. Guru tekan tombol simpan → `PresensiService.simpan()`.
9. `simpan()` memvalidasi ulang: lokasi, QR, sesi token, status non-hadir, sudah lengkap, jeda, jendela waktu.
10. Service menentukan:
    - jenis scan: `datang` atau `pulang` (`jenisScanBerikutnya`),
    - status: `tepatWaktu` / `terlambat` (`statusJikaScanSekarang`).
11. Aplikasi mengirim request ke API:
    - `POST /attendance/check-in` untuk datang,
    - `POST /attendance/check-out` untuk pulang.
    Body: `qr_token`, `latitude`, `longitude`, `note`.
12. Jika sukses, cache lokal diperbarui dan user kembali ke beranda; status presensi di home ikut diperbarui.

### B. Alur Profil Guru

1. `GuruHomePage` memuat `ProfilGuruPage` pada tab profil.
2. `ProfilGuruPage.initState()`:
   - isi data awal dari `AuthService` (`_syncFromAuth()`),
   - panggil `AuthService.fetchMe()` untuk ambil profil terbaru dari server (`GET /me`),
   - setelah data datang, UI di-refresh.
3. Halaman menampilkan kartu identitas, data pribadi, data mengajar, dan menu pengaturan.
4. Menu:
   - **Jadwal Mengajar** → buka `JadwalGuruPage`.
   - **Keluar** → konfirmasi → `AuthService.logout()` (`POST /auth/logout` + hapus token) → ke `LoginPage`.

### C. Alur Edit Profil Guru

1. User tekan **Edit Profil** di `ProfilGuruPage`.
2. `_editProfil()` membuka `EditProfilGuruPage` dengan data awal (`ProfilGuruData`).
3. User mengubah field yang diizinkan: **Nama Lengkap, Email, Alamat**.
4. Validasi form:
   - nama tidak boleh kosong,
   - email wajib dan format valid,
   - alamat tidak boleh kosong.
5. Tekan **Simpan Perubahan** → form divalidasi → data dikembalikan ke halaman profil via `Navigator.pop(context, updated)`.
6. `ProfilGuruPage` menerima hasil:
   - memanggil `AuthService.updateProfile(email: ..., alamat: ...)` ke `PUT /me`,
   - memperbarui state lokal (`setState`),
   - menampilkan snackbar "Profil berhasil diperbarui."

**Catatan penting untuk sidang:** field NIP, mata pelajaran, dan wali kelas ditampilkan sebagai data yang hanya bisa diubah admin. Pada implementasi saat ini, form edit mengirim perubahan email/alamat ke server melalui `AuthService.updateProfile()`; nama tampil di UI dan dikembalikan dari form (jelaskan sesuai kode yang ada).

---

## 4. Aturan Bisnis / Validasi yang Perlu Dikuasai

### Presensi
- **QR harus valid**: token QR harus sama dengan token resmi presensi.
- **Geofence (radius sekolah)**: presensi hanya diterima jika posisi guru berada dalam radius yang ditentukan.
- **GPS harus aktif & izin lokasi diberikan**.
- **Anti fake GPS**: lokasi palsu ditolak (`isMocked`).
- **Akurasi GPS**: sinyal buruk ditolak (batas akurasi maksimal 50 m).
- **Jendela waktu**:
  - check-in dibuka mulai jam masuk,
  - check-out dibuka mulai jam pulang.
- **Keterlambatan**: datang lewat batas masuk/toleransi dianggap terlambat.
- **Maksimal 2 scan per hari**: datang dan pulang.
- **Jeda minimal antar scan**: 5 menit.
- **Status non-hadir** (izin/sakit/dinas luar/alpa): presensi scan tidak diperlukan/ditolak.
- **Sumber aturan**: aturan waktu/lokasi diambil dari pengaturan web admin (`/attendance/today`), dengan fallback default di kode.

### Profil / Edit Profil
- Data profil diambil dari server (`/me`) saat halaman dibuka.
- Email harus format valid.
- Nama/alamat tidak boleh kosong.
- Logout menghapus token sesi lokal dan memanggil logout server.

---

## 5. Pertanyaan Dosen yang Sering Muncul + Cara Menjawab + Cara Tracing Kode

| Pertanyaan dosen | Cara menjawab singkat | Cara tracing kode |
|---|---|---|
| "Dari mana presensi dimulai?" | Dari tombol `Mulai Presensi` di `GuruHomePage`, lalu buka `PresensiScanPage`. | Buka `lib/screens/guru/guru_home_page.dart`, cari `_openPresensi` atau `Mulai Presensi`. |
| "Bagaimana cara aplikasi membaca QR?" | Pakai package `mobile_scanner`, kamera mendeteksi QR lalu `_proses()` memvalidasi token. | Buka `presensi_scan_page.dart`, cari `MobileScanner(`, `onDetect`, `_proses(`. |
| "QR yang valid itu dari mana?" | Dibandingkan dengan token konstanta `kodeQr` di service (harus sama persis). | Buka `presensi_service.dart`, cari `kodeQr` dan `validasiQr`. |
| "Bagaimana memastikan guru benar-benar di sekolah?" | Ambil GPS user, hitung jarak ke koordinat sekolah dengan `distanceBetween`, lalu cek <= radius. | Buka `presensi_service.dart`, cari `cekLokasi`, `distanceBetween`, `radiusSekolah`. |
| "Bagaimana mencegah fake GPS?" | Cek `pos.isMocked`; jika true, presensi ditolak. | Buka `presensi_service.dart`, cari `isMocked`. |
| "Kalau GPS tidak akurat gimana?" | Ditolak jika akurasi > 50 meter, user diminta coba di tempat terbuka. | Cari `akurasiMaksMeter` dan `pos.accuracy` di `presensi_service.dart`. |
| "Jam masuk/pulang ikut aturan siapa?" | Ikut pengaturan web admin yang disinkronkan dari API `/attendance/today`; ada fallback default. | Cari `sinkronkanPengaturanPresensi`, `_terapkanPengaturanPresensi`, `jamMasuk`, `jamPulang`. |
| "Bagaimana menentukan terlambat atau tepat waktu?" | Bandingkan menit waktu scan dengan `batasMasukMenit` (`jam masuk + toleransi`). | Cari `terlambatPada`, `batasMasukMenit`, `statusJikaScanSekarang`. |
| "Bagaimana membedakan presensi datang dan pulang?" | `jenisScanBerikutnya()`: jika belum ada log datang maka `datang`, jika sudah ada maka `pulang`. | Cari `jenisScanBerikutnya` di `presensi_service.dart`; lihat pemakaiannya di `simpan()`. |
| "Data presensi dikirim ke endpoint mana?" | Check-in ke `/attendance/check-in`, check-out ke `/attendance/check-out`. | Cari `'/attendance/check-in'` dan `'/attendance/check-out'` di `presensi_service.dart`. |
| "Kenapa ada konfirmasi sebelum simpan?" | Untuk menampilkan bukti lokasi/jarak, status cek, aturan waktu, dan mencegah simpan saat tidak valid. | Buka `presensi_konfirmasi_page.dart`, cari `_simpan`, `bisaSimpan`, `_kartuLokasi`. |
| "Data profil guru diambil dari mana?" | Dari `AuthService.fetchMe()` yang memanggil API `GET /me`. | Buka `profil_guru_page.dart` (`initState`, `_syncFromAuth`) lalu `auth_service.dart` (`fetchMe`). |
| "Field profil apa saja yang bisa diedit guru?" | Di form: nama, email, alamat. NIP/mapel/wali kelas hanya admin. | Buka `edit_profil_guru_page.dart`, lihat field & teks keterangan; cek `_editProfil()` di `profil_guru_page.dart`. |
| "Saat simpan edit profil, API mana yang dipanggil?" | `PUT /me` melalui `AuthService.updateProfile()`. | Cari `updateProfile` di `auth_service.dart` dan pemanggilannya di `profil_guru_page.dart`. |
| "Logout ngapain saja?" | Konfirmasi, panggil API logout, hapus token lokal, clear session, kembali ke login. | Cari `_logout` di `profil_guru_page.dart` dan `logout()` di `auth_service.dart`. |
| "Kalau token habis/401 gimana?" | `ApiClient` mencoba refresh token lalu mengulang request. | Buka `api_client.dart`, cari `refresh`, `401`, interceptor/logika refresh token. |
| "Kenapa ada cache lokal presensi?" | Untuk menyimpan status/log hari ini di memori agar UI cepat update setelah simpan/sinkron. | Cari `_data`, `_key`, `hariIni`, `sinkronkanHariIni` di `presensi_service.dart`. |

---

## 6. Cara Tracing Kode Saat Dosen Menunjuk Fungsi

### Langkah cepat (paling efektif saat sidang)

1. **Mulai dari layar yang terlihat user** (tombol/menu).
2. **Cari handler-nya** (`onTap`, `onPressed`, fungsi `_open...`, `_simpan...`).
3. **Ikuti pemanggilan service** (`PresensiService.instance...`, `AuthService.instance...`).
4. **Buka model/data** untuk menjelaskan struktur data.
5. **Buka endpoint API** di service/client untuk menjelaskan komunikasi backend.

### Pola pencarian yang berguna

Gunakan fitur Search di VS Code (`Ctrl+Shift+F`) atau terminal.

```powershell
# Cari tombol/entry presensi
Select-String -Path "lib\screens\guru\guru_home_page.dart" -Pattern "Mulai Presensi|_openPresensi|PresensiScanPage"

# Cari alur scan QR
Select-String -Path "lib\screens\guru\presensi\presensi_scan_page.dart" -Pattern "MobileScanner|onDetect|_proses|validasiQr|cekLokasi"

# Cari fungsi inti presensi
Select-String -Path "lib\services\presensi_service.dart" -Pattern "cekLokasi|simpan|sinkronkanHariIni|jenisScanBerikutnya|statusJikaScanSekarang|validasiQr"

# Cari endpoint presensi
Select-String -Path "lib\services\presensi_service.dart" -Pattern "/attendance|check-in|check-out"

# Cari alur profil/edit profil
Select-String -Path "lib\screens\guru\profile\*.dart" -Pattern "fetchMe|updateProfile|_editProfil|Navigator.push"

# Cari endpoint auth/profil
Select-String -Path "lib\services\auth_service.dart" -Pattern "/me|/auth|updateProfile|logout|fetchMe"

# Cari siapa yang memakai PresensiService/AuthService
Select-String -Path "lib\screens\guru\*.dart","lib\screens\guru\*\*.dart" -Pattern "PresensiService|AuthService"
```

Jika `rg` (ripgrep) tersedia, lebih cepat:

```powershell
rg -n "Mulai Presensi|_openPresensi" lib/screens/guru/guru_home_page.dart
rg -n "cekLokasi|simpan|check-in|check-out|/attendance" lib/services/presensi_service.dart
rg -n "fetchMe|updateProfile|/me|/auth" lib/services/auth_service.dart
rg -n "PresensiService|AuthService" lib/screens/guru
```

### Shortcut VS Code yang membantu saat demo

- `Ctrl+P` — cepat buka file berdasarkan nama (`presensi_service`, `profil_guru_page`).
- `Ctrl+F` — cari teks di file yang sedang dibuka.
- `Ctrl+Shift+F` — cari di seluruh project.
- `F12` / `Ctrl+Click` — lompat ke definisi fungsi/class.
- `Shift+F12` — lihat semua referensi (siapa yang memanggil fungsi).

---

## 7. Urutan Belajar yang Disarankan (Malam Sebelum Sidang)

1. **Baca alur presensi end-to-end**: `guru_home_page.dart` → `presensi_scan_page.dart` → `presensi_konfirmasi_page.dart` → `presensi_service.dart` → `presensi_model.dart`.
2. **Hafalkan validasi presensi**: QR, GPS aktif, izin lokasi, anti fake GPS, akurasi, radius, jendela waktu, jeda, max 2 scan.
3. **Baca alur profil**: `profil_guru_page.dart` → `auth_service.dart` (`fetchMe`, `logout`).
4. **Baca alur edit profil**: `edit_profil_guru_page.dart` → balik ke `profil_guru_page.dart` (`_editProfil`) → `auth_service.dart` (`updateProfile`).
5. **Latihan tracing cepat**: pilih 1 pertanyaan dosen, lalu tunjukkan kode dari UI sampai service/API.

---

## 8. Poin Jawaban Singkat (Cheat Sheet)

- **Presensi guru** = scan QR + validasi lokasi/geofence + validasi waktu aturan admin + simpan check-in/out ke API.
- **Lokasi valid** = GPS aktif, izin ada, bukan fake GPS, akurasi cukup, jarak ke sekolah <= radius.
- **Datang/pulang** ditentukan otomatis oleh sistem berdasarkan log presensi hari ini.
- **Profil guru** = data ditarik dari `/me`, ditampilkan di `ProfilGuruPage`.
- **Edit profil** = form validasi lokal, lalu update ke server via `PUT /me`.
- **Keamanan sesi** = request pakai Bearer token; jika token expired, client mencoba refresh token.

---

## 9. Checklist Sebelum Sidang

- [ ] Bisa menjelaskan alur presensi dari tombol sampai data tersimpan.
- [ ] Bisa menunjuk fungsi `cekLokasi()` dan menjelaskan validasinya.
- [ ] Bisa menunjuk fungsi `simpan()` dan menjelaskan endpoint check-in/out.
- [ ] Bisa menjelaskan bedanya `tepatWaktu` dan `terlambat`.
- [ ] Bisa menjelaskan dari mana data profil dimuat (`fetchMe` / `/me`).
- [ ] Bisa menjelaskan field mana yang bisa diedit guru dan mana yang hanya admin.
- [ ] Bisa menjelaskan alur logout dan pemanggilan API profil (`/me`).
- [ ] Bisa tracing kode pakai Search (`Ctrl+Shift+F`) / Go to Definition (`F12`).
