# Dokumentasi API Madrasahku (v1)

Dokumen ini merangkum seluruh endpoint REST API yang dibutuhkan dan digunakan oleh aplikasi mobile **Madrasahku** (`madrasahku-app`) dengan backend **MTs Al-Huda Website** (`mts-alhuda-website`).

---

## 1. Informasi Umum

- **Base URL (Production):** `https://mts-alhuda-gondang.nukimala.my.id/api/v1`
- **Base URL (Lokal / LAN):** `http://192.168.1.100/mts-alhuda-website/api/v1`
- **Format Data:** `application/json; charset=utf-8` (kecuali upload lampiran menggunakan `multipart/form-data`)
- **Autentikasi:** Bearer Token (`Authorization: Bearer <access_token>`)
- **Timeout Koneksi (Flutter):** `30 detik` (`AppConstants.connectTimeout`)
- **Method Override:** Untuk server yang membatasi `PUT`/`DELETE`, router mendukung `POST` dengan header `X-HTTP-Method-Override` atau field `_method`.

### Format Respons Standar

**Berhasil:**
```json
{
  "success": true,
  "data": { ... },
  "meta": { ... }
}
```

**Gagal / Error:**
```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Pesan kesalahan dalam Bahasa Indonesia."
  }
}
```

> **Auto-Refresh Token:** Apabila endpoint mengembalikan HTTP `401 Unauthorized`, `ApiClient` di aplikasi Flutter otomatis memanggil `POST /auth/refresh` dan mengulang permintaan (`GET`, `POST`, `PUT`, `DELETE`, `postMultipart`) satu kali.

---

## 2. Health & Konfigurasi Publik

| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/health` | Tidak | Mengecek status API dan daftar endpoint tersedia |
| `GET` | `/settings/public` | Tidak | Mengambil pengaturan publik madrasah |

---

## 3. Autentikasi & Profil Pengguna (`auth_service.dart`)

| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `POST` | `/auth/login` | Tidak | Login Admin, Guru, atau Siswa |
| `POST` | `/auth/refresh` | Tidak (pakai `refresh_token`) | Memperbarui `access_token` yang kedaluwarsa |
| `POST` | `/auth/logout` | Ya | Keluar dan mencabut sesi token di server |
| `POST` | `/auth/change-password` | Ya | Mengubah password akun yang sedang login |
| `POST` | `/auth/forgot-password` | Tidak | Mencatat permintaan reset password (`email` / `identifier`) |
| `GET` | `/me` | Ya | Mengambil data profil & peran pengguna saat ini |
| `PUT` / `POST` | `/me` | Ya | Memperbarui profil pengguna (`name`, `username`, `email`, `alamat`, `no_hp`) |

### Contoh Payload

**`POST /auth/login`**
```json
{
  "identifier": "siswa9a",
  "password": "123"
}
```

**`POST /auth/change-password`**
```json
{
  "current_password": "123",
  "new_password": "password_baru"
}
```

**`POST /auth/forgot-password`**
```json
{
  "email": "siswa9a"
}
```

---

## 4. Konten Publik & Informasi Sekolah (`konten_service.dart`)

Digunakan pada beranda / halaman informasi sekolah untuk berita, pengumuman, agenda, fasilitas, dan galeri.

| Method | Endpoint | Auth | Query Params | Kegunaan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/posts` | Tidak | `page`, `per_page`, `q`, `featured` | Daftar berita terbit (`data.berita`) |
| `GET` | `/posts/{slug}` | Tidak | — | Detail berita terbit |
| `GET` | `/announcements` | Tidak | `page`, `per_page` | Daftar pengumuman terbit |
| `GET` | `/agendas` | Tidak | `page`, `per_page` | Daftar agenda kegiatan sekolah |
| `GET` | `/facilities` | Tidak | `page`, `per_page` | Daftar fasilitas sekolah |
| `GET` | `/galleries` | Tidak | `page`, `per_page` | Daftar galeri foto kegiatan |
| `GET` | `/pages/{slug}` | Tidak | — | Detail halaman statis website |

---

## 5. Master Data Akademik (`master_data_service.dart`, `guru_service.dart`, `siswa_service.dart`)

Digunakan oleh **Admin** untuk mengelola data induk, serta oleh form **Jadwal** untuk dropdown dinamis.

### A. Data Kelas
| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/kelas` | Ya | Daftar seluruh kelas |
| `POST` | `/kelas` | Ya (Admin) | Tambah kelas baru |
| `PUT` / `POST` | `/kelas/{id}` | Ya (Admin) | Ubah data kelas |
| `DELETE` | `/kelas/{id}` | Ya (Admin) | Hapus kelas |

### B. Data Mata Pelajaran
| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/mata-pelajaran` | Ya | Daftar seluruh mata pelajaran |
| `POST` | `/mata-pelajaran` | Ya (Admin) | Tambah mata pelajaran |
| `PUT` / `POST` | `/mata-pelajaran/{id}` | Ya (Admin) | Ubah mata pelajaran |
| `DELETE` | `/mata-pelajaran/{id}` | Ya (Admin) | Hapus mata pelajaran |

### C. Data Guru
| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/guru` | Ya | Daftar guru (mendukung filter/pencarian) |
| `GET` | `/guru/{id}` | Ya | Detail guru |
| `POST` | `/guru` | Ya (Admin) | Tambah akun & profil guru |
| `PUT` / `POST` | `/guru/{id}` | Ya (Admin) | Ubah data guru |
| `DELETE` / `POST` | `/guru/{id}` / `/guru/{id}/delete` | Ya (Admin) | Hapus guru |

### D. Data Siswa
| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/siswa` | Ya | Daftar siswa (mendukung filter kelas/pencarian) |
| `GET` | `/siswa/{id}` | Ya | Detail siswa |
| `POST` | `/siswa` | Ya (Admin) | Tambah akun & profil siswa |
| `PUT` / `POST` | `/siswa/{id}` | Ya (Admin) | Ubah data siswa |
| `DELETE` / `POST` | `/siswa/{id}` / `/siswa/{id}/delete` | Ya (Admin) | Hapus siswa |

---

## 6. Jadwal Pelajaran (`jadwal_service.dart`)

| Method | Endpoint | Auth | Query / Body | Kegunaan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/schedules` | Ya | Filter opsional (`kelas`, `day_of_week`, dll.) | Ambil jadwal sesuai peran (Admin: semua, Guru: jadwal mengajar, Siswa: jadwal kelasnya) |
| `POST` | `/schedules` | Ya (Admin) | `kelas`, `mapel`, `guru`, `day_of_week`, `start_time`, `end_time`, `ruang` | Tambah jadwal baru / sinkron impor jadwal |
| `PUT` / `POST` | `/schedules/{id}` | Ya (Admin) | Sama seperti `POST` | Ubah jadwal yang ada |
| `DELETE` | `/schedules/{id}` | Ya (Admin) | — | Hapus jadwal |

---

## 7. Pembelajaran: Topik, Materi & Tugas (`materi_service.dart`, `tugas_service.dart`)

### A. Topik & Materi
| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/teacher/topics` | Ya (Guru) | Ambil daftar topik/bab pembelajaran |
| `POST` | `/teacher/topics` | Ya (Guru) | Buat topik/bab baru |
| `DELETE` | `/teacher/topics/{id}` | Ya (Guru) | Hapus topik/bab |
| `GET` | `/materials` | Ya (Guru/Siswa) | Ambil daftar materi pembelajaran |
| `POST` | `/teacher/materials` atau `/materials` | Ya (Guru) | Buat materi baru (JSON atau `multipart/form-data` untuk upload lampiran) |
| `PUT` / `POST` | `/teacher/materials/{id}` atau `/materials/{id}` | Ya (Guru pemilik) | Ubah materi (dilindungi cek kepemilikan `guru_id`/`created_by`) |
| `DELETE` | `/teacher/materials/{id}` atau `/materials/{id}` | Ya (Guru pemilik) | Hapus materi |

### B. Tugas & Pengumpulan (Submission)
| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/teacher/assignments` | Ya (Guru) | Ambil daftar kelas & mata pelajaran yang diampu guru |
| `GET` | `/assignments` | Ya (Guru/Siswa) | Ambil daftar tugas (mendukung filter kelas/mapel) |
| `GET` | `/assignments/{publicId}` | Ya | Ambil detail satu tugas |
| `POST` | `/teacher/assignments` atau `/assignments` | Ya (Guru) | Buat tugas baru (JSON atau `multipart/form-data`) |
| `PUT` / `POST` | `/teacher/assignments/{id}` atau `/assignments/{id}` | Ya (Guru pemilik) | Ubah tugas (dilindungi cek kepemilikan `guru_id`/`created_by`) |
| `DELETE` | `/teacher/assignments/{id}` atau `/assignments/{id}` | Ya (Guru pemilik) | Hapus tugas |
| `POST` | `/assignments/{publicId}/submit` | Ya (Siswa) | Kumpulkan tugas oleh siswa (JSON atau `multipart/form-data` file) |
| `GET` | `/teacher/assignments/{id}/submissions` atau `/assignments/{id}/submissions` | Ya (Guru) | Monitoring daftar pengumpulan tugas siswa |
| `POST` | `/teacher/submissions/{id}/grade` | Ya (Guru) | *(Tersedia di backend)* Beri nilai pada pengumpulan siswa |

---

## 8. Presensi Guru (`presensi_service.dart`)

| Method | Endpoint | Auth | Query / Body | Kegunaan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/attendance/today` | Ya (Guru) | — | Status presensi guru hari ini (sudah check-in / check-out) |
| `POST` | `/attendance/check-in` | Ya (Guru) | `qr_token`, `latitude`, `longitude`, `notes` | Mencatat presensi datang |
| `POST` | `/attendance/check-out` | Ya (Guru) | `qr_token`, `latitude`, `longitude`, `notes` | Mencatat presensi pulang |
| `GET` | `/attendance/history` | Ya (Guru) | `month=YYYY-MM` | Riwayat presensi bulanan guru |
| `GET` | `/attendance/recap` | Ya (Admin) | `month`, `start_date`, `end_date`, `mapel`, `kelas` | Rekapitulasi presensi untuk Admin |

---

## 9. Notifikasi (`ApiRouter.php`)

*(Tersedia di backend router untuk notifikasi aplikasi)*

| Method | Endpoint | Auth | Kegunaan |
| :--- | :--- | :--- | :--- |
| `GET` | `/notifications` | Ya | Daftar notifikasi pengguna |
| `POST` | `/notifications/{id}/read` | Ya | Tandai satu notifikasi telah dibaca |
| `POST` | `/notifications/read-all` | Ya | Tandai seluruh notifikasi telah dibaca |
