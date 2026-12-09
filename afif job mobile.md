# Pertanyaan Sidang dan Panduan Jawaban

## Peta Route, File, dan Skenario Pengujian

Gunakan catatan ini untuk menelusuri route, menemukan file yang menangani prosesnya,
dan menjalankan pengujian dasar. Aplikasi menggunakan navigasi `MaterialPageRoute`,
bukan route URL atau named route.

| Skenario | Route | File utama yang terkait | Hasil yang diharapkan |
|---|---|---|---|
| Login admin | `SplashScreen → LoginPage → AdminHomePage` | `lib/main.dart` → `lib/screens/auth/splash_screen.dart` → `lib/screens/auth/login_page.dart` → `lib/screens/admin/admin_home_page.dart` → `lib/services/auth_service.dart` | Setelah login berhasil dengan akun admin, Beranda Admin tampil. |
| Membuka profil admin | `AdminHomePage → AdminProfilePage` | `lib/screens/admin/admin_home_page.dart` → `lib/screens/admin/profil/admin_profile_page.dart` | Informasi profil admin tampil. |
| Mengubah profil admin | `AdminHomePage → AdminProfilePage → EditAdminProfilePage` | `lib/screens/admin/admin_home_page.dart` → `lib/screens/admin/profil/admin_profile_page.dart` → `lib/screens/admin/profil/edit_admin_profile_page.dart` → `lib/services/auth_service.dart` | Perubahan profil tersimpan dan informasi terbaru tampil kembali. |
| Menambah atau mengubah kelas | `AdminHomePage → DataKelasPage → TambahKelasPage` | `lib/screens/admin/admin_home_page.dart` → `lib/screens/admin/kelas/data_kelas_page.dart` → `lib/screens/admin/kelas/tambah_kelas_page.dart` → `lib/services/master_data_service.dart` | Data kelas berhasil disimpan dan tampil pada daftar kelas. |
| Menambah atau mengubah mata pelajaran | `AdminHomePage → DataMapelPage → TambahMapelPage` | `lib/screens/admin/admin_home_page.dart` → `lib/screens/admin/mapel/data_mapel_page.dart` → `lib/screens/admin/mapel/tambah_mapel_page.dart` → `lib/services/master_data_service.dart` | Data mata pelajaran berhasil disimpan dan tampil pada daftar. |
| Menambah atau mengubah jadwal | `AdminHomePage → DataJadwalPage → TambahJadwalPage` | `lib/screens/admin/admin_home_page.dart` → `lib/screens/admin/jadwal/data_jadwal_page.dart` → `lib/screens/admin/jadwal/tambah_jadwal_page.dart` → `lib/services/jadwal_service.dart` | Jadwal berhasil disimpan dan tampil sesuai tahun ajaran, semester, kelas, serta hari yang dipilih. |
| Mengimpor jadwal Excel | `AdminHomePage → DataJadwalPage → PratinjauImporJadwalPage` | `lib/screens/admin/jadwal/data_jadwal_page.dart` → `lib/screens/admin/jadwal/pratinjau_impor_jadwal_page.dart` → `lib/services/jadwal_excel_importer.dart` → `lib/services/jadwal_service.dart` | Isi file dapat diperiksa di pratinjau, lalu jadwal valid berhasil diimpor. |
| Logout admin | `AdminHomePage → LoginPage` | `lib/screens/admin/admin_home_page.dart` → `lib/services/auth_service.dart` → `lib/screens/auth/login_page.dart` | Sesi diakhiri dan pengguna kembali ke halaman login; tombol Back tidak membuka dashboard sebelumnya. |

Dokumen ini berisi pertanyaan penguji yang sesuai dengan jobdesk implementasi:
halaman utama, data dan tambah kelas, data dan tambah mata pelajaran, jadwal,
impor jadwal Excel, profil admin, serta service dan model pendukung.

## 1. Halaman Utama Admin

### Pertanyaan 1

**Jelaskan alur navigasi dari halaman utama admin ke halaman profil!**

**Cara menjawab:**
Uraikan bahwa tombol profil pada header memanggil `_openProfile()`. Fungsi tersebut
menggunakan `Navigator.push` untuk membuka `AdminProfilePage`. Setelah halaman
profil ditutup, `mounted` diperiksa lalu `setState()` dipanggil agar data terbaru
dibaca kembali.

**Lokasi kode:**

- [admin_home_page.dart, fungsi `_openProfile`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/admin_home_page.dart:23>)
- [admin_home_page.dart, fungsi `_logout`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/admin_home_page.dart:31>)
- [admin_home_page.dart, fungsi `build`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/admin_home_page.dart:40>)

**Fungsi kode:**

```dart
Future<void> _openProfile() async {
  await Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => const AdminProfilePage()),
  );
  if (mounted) setState(() {});
}
```

**Penjelasan kode:**
`Navigator.push` membuka halaman profil dan menunggu pengguna menutupnya.
`mounted` memastikan `setState()` hanya dijalankan apabila halaman utama masih
terpasang pada widget tree.

### Pertanyaan 2

**Bagaimana sistem melakukan logout dan menghapus riwayat halaman sebelumnya?**

**Cara menjawab:**
Saat `_logout()` dijalankan, aplikasi memanggil `AuthService.instance.logout()`
untuk mengakhiri sesi. Kemudian `pushAndRemoveUntil` membuka login dan menghapus
semua route lama agar pengguna tidak dapat kembali dengan tombol back.

**Lokasi kode:**

- [admin_home_page.dart, fungsi `_logout`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/admin_home_page.dart:31>)
- [auth_service.dart, fungsi `logout`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/auth_service.dart:395>)

**Fungsi kode:**

```dart
void _logout() {
  AuthService.instance.logout();
  Navigator.of(context).pushAndRemoveUntil<void>(
    MaterialPageRoute(builder: (_) => const LoginPage()),
    (_) => false,
  );
}
```

**Penjelasan kode:**
`(_) => false` membuat seluruh route sebelumnya dihapus dari stack navigasi.

---

## 2. Data dan Tambah Kelas

### Pertanyaan 3

**Jelaskan proses pengambilan data kelas saat halaman dibuka!**

**Cara menjawab:**
`initState()` memanggil `_fetchKelas()`. Fungsi tersebut mengaktifkan loading,
memanggil `fetchKelas()` pada service, menyimpan hasil ke `_kelasList`, lalu
menonaktifkan loading. Jika terjadi error, pesan error disimpan dan loading
tetap dihentikan.

**Lokasi kode:**

- [data_kelas_page.dart, fungsi `initState`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/data_kelas_page.dart:36>)
- [data_kelas_page.dart, fungsi `_fetchKelas`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/data_kelas_page.dart:52>)

**Fungsi kode:**

```dart
void initState() {
  super.initState();
  _fetchKelas();
}

Future<void> _fetchKelas() async {
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });

  try {
    final items = await MasterDataService.instance.fetchKelas();
    if (!mounted) return;
    setState(() {
      _kelasList = items;
      _isLoading = false;
    });
  } catch (e) {
    if (!mounted) return;
    setState(() {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
    });
  }
}
```

**Penjelasan kode:**
`setState()` memperbarui indikator loading dan daftar kelas. Pemeriksaan
`mounted` mencegah pembaruan UI setelah halaman ditutup.

### Pertanyaan 4

**Bagaimana pencarian nama dan filter tingkat kelas bekerja?**

**Cara menjawab:**
Getter `_filtered` memfilter `_kelasList` berdasarkan dua syarat: nama kelas
memuat kata kunci pencarian dan tingkat sama dengan filter yang dipilih atau
filter bernilai `Semua`.

**Lokasi kode:**

- [data_kelas_page.dart, getter `_filtered`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/data_kelas_page.dart:78>)

**Fungsi kode:**

```dart
List<KelasItem> get _filtered => _kelasList
    .where(
      (kelas) =>
          kelas.nama.toLowerCase().contains(_keyword.trim().toLowerCase()) &&
          (_selectedTingkat == 'Semua' ||
              kelas.tingkat == _selectedTingkat),
    )
    .toList();
```

**Penjelasan kode:**
Pencarian dibuat tidak peka huruf besar/kecil dengan `toLowerCase()`. Nilai
spasi pencarian dihilangkan menggunakan `trim()`.

### Pertanyaan 5

**Jelaskan alur tambah dan edit kelas!**

**Cara menjawab:**
Halaman data membuka `TambahKelasPage`. Jika `kelas` bernilai `null`, hasil
form dikirim ke `createKelas()`. Jika ada objek lama dan memiliki `id`, hasil
form dikirim ke `updateKelas()`. Setelah berhasil, daftar dimuat ulang.

**Lokasi kode:**

- [data_kelas_page.dart, fungsi `_openForm`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/data_kelas_page.dart:92>)
- [tambah_kelas_page.dart, fungsi `_submit`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/tambah_kelas_page.dart:127>)

**Fungsi kode:**

```dart
Future<void> _openForm({KelasItem? kelas}) async {
  final result = await Navigator.push<KelasItem>(
    context,
    MaterialPageRoute(builder: (_) => TambahKelasPage(kelas: kelas)),
  );
  if (!mounted || result == null) return;

  try {
    if (kelas == null) {
      await MasterDataService.instance.createKelas(result);
    } else if (kelas.id != null) {
      await MasterDataService.instance.updateKelas(kelas.id!, result);
    }
    _fetchKelas();
  } catch (e) {
    // Tampilkan pesan kegagalan.
  }
}
```

```dart
void _submit() {
  if (!_formKey.currentState!.validate()) return;
  final previous = widget.kelas;

  Navigator.pop(
    context,
    KelasItem(
      nama: _namaController.text.trim(),
      tingkat: _selectedTingkat!,
      waliKelas:
          _selectedWali == _waliBelumDitentukan ? null : _selectedWali,
      tahunAjaran: _tahunController.text.trim(),
      jumlahSiswa: previous?.jumlahSiswa ?? 0,
    ),
  );
}
```

**Penjelasan kode:**
Validasi form harus berhasil sebelum data dikirim. Pada edit, jumlah siswa lama
dipertahankan agar form tidak mengubah data siswa secara tidak sengaja.

### Pertanyaan 6

**Bagaimana konfirmasi dan proses penghapusan kelas dilakukan?**

**Cara menjawab:**
Sebelum hapus, aplikasi menampilkan `AlertDialog` yang menghasilkan `true` atau
`false`. Penghapusan hanya dijalankan jika disetujui, halaman masih aktif, dan
kelas memiliki ID.

**Lokasi kode:**

- [data_kelas_page.dart, fungsi `_confirmDelete`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/data_kelas_page.dart:135>)
- [data_kelas_page.dart, fungsi `_handleAction`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/data_kelas_page.dart:191>)

**Fungsi kode:**

```dart
Future<void> _confirmDelete(KelasItem kelas) async {
  final hapus = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus Kelas'),
      content: Text('Yakin ingin menghapus kelas ${kelas.nama}?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (hapus == true && mounted && kelas.id != null) {
    await MasterDataService.instance.deleteKelas(kelas.id!);
    _fetchKelas();
  }
}
```

**Penjelasan kode:**
Nilai `true` menandakan persetujuan pengguna. `mounted` dan pemeriksaan `id`
menjaga proses hanya berjalan pada kondisi yang aman.

### Pertanyaan 7

**Mengapa `_loadGuru()` diperlukan pada form tambah dan edit kelas?**

**Cara menjawab:**
Fungsi ini mengambil daftar guru untuk mengisi dropdown wali kelas. Nama guru
dinormalisasi, nama kosong diabaikan, dan duplikat dihilangkan.

**Lokasi kode:**

- [tambah_kelas_page.dart, fungsi `_loadGuru`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/kelas/tambah_kelas_page.dart:81>)

**Fungsi kode:**

```dart
Future<void> _loadGuru() async {
  setState(() {
    _isLoadingGuru = true;
    _guruLoadError = null;
  });

  try {
    final gurus = await GuruService().fetchAll();
    if (!mounted) return;
    final guruNames = gurus
        .map((g) => g.nama.trim())
        .where((nama) => nama.isNotEmpty)
        .toSet();
    setState(() {
      _waliKelasList = <String>{
        _waliBelumDitentukan,
        ...guruNames,
        ?_selectedWali,
      }.toList();
      _isLoadingGuru = false;
    });
  } catch (e) {
    if (!mounted) return;
    setState(() {
      _isLoadingGuru = false;
      _guruLoadError =
          e.toString().replaceFirst('Exception: ', '');
    });
  }
}
```

**Penjelasan kode:**
Pilihan tetap menyediakan opsi `Belum ditentukan`. Set digunakan agar nama guru
yang sama tidak muncul berulang.

---

## 3. Data dan Tambah Mata Pelajaran

### Pertanyaan 8

**Bagaimana pencarian mata pelajaran berdasarkan nama, kode, dan kelompok dilakukan?**

**Cara menjawab:**
Getter `_filtered` membuat kata kunci menjadi huruf kecil lalu memeriksa nama,
kode, dan kelompok mapel menggunakan `contains`.

**Lokasi kode:**

- [data_mapel_page.dart, getter `_filtered`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/mapel/data_mapel_page.dart:78>)

**Fungsi kode:**

```dart
List<MapelItem> get _filtered => _mapelList.where((mapel) {
  final keyword = _keyword.trim().toLowerCase();
  return mapel.nama.toLowerCase().contains(keyword) ||
      mapel.kode.toLowerCase().contains(keyword) ||
      mapel.kelompok.toLowerCase().contains(keyword);
}).toList();
```

**Penjelasan kode:**
Satu kata kunci dapat digunakan untuk mencari tiga jenis informasi sekaligus.

### Pertanyaan 9

**Jelaskan proses tambah, edit, dan hapus mata pelajaran!**

**Cara menjawab:**
Halaman data membuka form pada `_openForm()`. Jika objek mapel kosong, aplikasi
memanggil `createMapel()`. Jika ada data lama, aplikasi memanggil
`updateMapel()`. Penghapusan menggunakan dialog konfirmasi dan
`deleteMapel()`.

**Lokasi kode:**

- [data_mapel_page.dart, fungsi `_openForm`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/mapel/data_mapel_page.dart:89>)
- [data_mapel_page.dart, fungsi `_confirmDelete`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/mapel/data_mapel_page.dart:132>)
- [tambah_mapel_page.dart, fungsi `_submit`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/mapel/tambah_mapel_page.dart:61>)

**Fungsi kode:**

```dart
if (mapel == null) {
  await MasterDataService.instance.createMapel(result);
} else if (mapel.id != null) {
  await MasterDataService.instance.updateMapel(mapel.id!, result);
}
_fetchMapel();
```

```dart
void _submit() {
  if (!_formKey.currentState!.validate()) return;
  final previous = widget.mapel;

  Navigator.pop(
    context,
    MapelItem(
      nama: _namaController.text.trim(),
      kode: _kodeController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      kelompok: _selectedKelompok!,
      aktif: previous?.aktif ?? true,
    ),
  );
}
```

**Penjelasan kode:**
Pada mode edit, status aktif lama dipertahankan. Pada mode tambah, status baru
bernilai aktif secara default.

### Pertanyaan 10

**Bagaimana fitur aktif/nonaktif mata pelajaran diimplementasikan?**

**Cara menjawab:**
`_toggleStatus()` membuat salinan objek mapel dengan status kebalikannya,
kemudian mengirim objek tersebut melalui `updateMapel()`. Daftar dimuat ulang
agar tampilan status memperlihatkan data terbaru.

**Lokasi kode:**

- [data_mapel_page.dart, fungsi `_toggleStatus`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/mapel/data_mapel_page.dart:189>)
- [mapel_model.dart, fungsi `copyWith`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/mapel_model.dart:62>)

**Fungsi kode:**

```dart
final updated = mapel.copyWith(aktif: !mapel.aktif);
await MasterDataService.instance.updateMapel(mapel.id!, updated);
_fetchMapel();
```

**Penjelasan kode:**
`copyWith()` membuat objek baru tanpa mengubah seluruh data mapel secara
manual. Operator `!` membalik status aktif menjadi tidak aktif, atau sebaliknya.

---

## 4. Service dan Model Pendukung

### Pertanyaan 11

**Mengapa digunakan pola Singleton pada `MasterDataService`?**

**Cara menjawab:**
Singleton memastikan aplikasi menggunakan satu instance service yang sama.
Dengan demikian semua halaman berbagi konfigurasi dan klien API yang sama.

**Lokasi kode:**

- [master_data_service.dart, deklarasi service](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/master_data_service.dart:5>)

**Fungsi kode:**

```dart
class MasterDataService {
  MasterDataService._();
  static final MasterDataService instance =
      MasterDataService._();
}
```

**Penjelasan kode:**
Constructor dibuat privat sehingga objek hanya dapat dibuat oleh kelas itu
sendiri melalui `instance`.

### Pertanyaan 12

**Jelaskan CRUD kelas dan mata pelajaran pada service!**

**Cara menjawab:**
Service menggunakan metode `GET`, `POST`, `PUT`, dan `DELETE` melalui
`ApiClient`. Setiap respons diperiksa menggunakan `res.success`. Jika gagal,
service melempar `Exception` agar UI menampilkan pesan.

**Lokasi kode:**

- [master_data_service.dart, fungsi `fetchKelas`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/master_data_service.dart:13>)
- [master_data_service.dart, fungsi `createKelas`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/master_data_service.dart:32>)
- [master_data_service.dart, fungsi `updateKelas`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/master_data_service.dart:48>)
- [master_data_service.dart, fungsi `deleteKelas`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/master_data_service.dart:64>)
- [master_data_service.dart, fungsi CRUD mapel](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/master_data_service.dart:74>)

**Fungsi kode:**

```dart
final res = await ApiClient.instance.get('/kelas');
if (!res.success) {
  throw Exception(res.errorMessage ?? 'Gagal memuat data kelas');
}

final resCreate = await ApiClient.instance.post(
  '/kelas',
  body: k.toJson(),
);

final resUpdate = await ApiClient.instance.put(
  '/kelas/$id',
  body: k.toJson(),
);

final resDelete =
    await ApiClient.instance.delete('/kelas/$id');
```

**Penjelasan kode:**
Data dikirim dalam bentuk JSON melalui `toJson()`. Respons `List` dikonversi
menjadi model menggunakan `fromJson()`.

### Pertanyaan 13

**Apa fungsi `fromJson()` dan `toJson()` pada model?**

**Cara menjawab:**
`fromJson()` mengubah data JSON dari API menjadi objek Dart. `toJson()` mengubah
objek Dart menjadi JSON agar dapat dikirim ke server. Model juga menangani
perbedaan nama field dan konversi tipe.

**Lokasi kode:**

- [kelas_model.dart, fungsi `fromJson`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/kelas_model.dart:20>)
- [kelas_model.dart, fungsi `toJson`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/kelas_model.dart:47>)
- [mapel_model.dart, fungsi `fromJson`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/mapel_model.dart:26>)
- [mapel_model.dart, fungsi `toJson`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/mapel_model.dart:53>)

**Fungsi kode:**

```dart
factory KelasItem.fromJson(Map<String, dynamic> json) {
  return KelasItem(
    id: json['id'] is int
        ? json['id'] as int
        : int.tryParse(json['id']?.toString() ?? ''),
    nama: (json['nama_kelas'] ?? json['name'] ?? '').toString(),
    tingkat: (json['tingkat'] ?? json['level'] ?? '7').toString(),
    waliKelas: json['wali_kelas']?.toString(),
    tahunAjaran: (json['tahun_ajaran'] ?? '2026/2027').toString(),
  );
}

Map<String, dynamic> toJson() => {
      'nama_kelas': nama,
      'tingkat': tingkat,
      'wali_kelas': waliKelas,
      'tahun_ajaran': tahunAjaran,
    };
```

**Penjelasan kode:**
Model menerima beberapa kemungkinan nama field API sehingga aplikasi lebih
tahan terhadap perbedaan respons backend.

---

## 5. Jadwal dan Tambah Jadwal

### Pertanyaan 14

**Jelaskan alur tambah dan edit jadwal!**

**Cara menjawab:**
`_openForm()` membuka `TambahJadwalPage` sambil meneruskan tahun ajaran,
semester, kelas, hari, dan objek jadwal lama. Jika objek lama tersedia, form
berjalan dalam mode edit.

**Lokasi kode:**

- [data_jadwal_page.dart, fungsi `_openForm`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/data_jadwal_page.dart:78>)
- [tambah_jadwal_page.dart, fungsi `initState`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/tambah_jadwal_page.dart:73>)
- [tambah_jadwal_page.dart, fungsi `_simpan`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/tambah_jadwal_page.dart:248>)

**Fungsi kode:**

```dart
Future<void> _openForm({JadwalPelajaran? jadwal}) async {
  final saved = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => TambahJadwalPage(
        tahunAjaran: _tahunAjaran,
        semester: _semester,
        kelas: jadwal?.kelas ?? _filterKelas,
        hari: jadwal?.hari ?? _filterHari ?? HariSekolah.senin,
        jadwal: jadwal,
      ),
    ),
  );
  if (saved == true && mounted) setState(() {});
}
```

**Penjelasan kode:**
Nilai `saved == true` menandakan penyimpanan berhasil. Halaman daftar kemudian
dibangun ulang untuk menampilkan perubahan.

### Pertanyaan 15

**Dari mana dropdown kelas, ruang, mapel, dan guru mendapatkan data?**

**Cara menjawab:**
`_loadMasterData()` memanggil tiga service secara paralel: `MasterDataService`
untuk kelas dan mapel, serta `GuruService` untuk guru. Hasilnya dipisah,
dinormalisasi, lalu disimpan ke daftar dropdown.

**Lokasi kode:**

- [tambah_jadwal_page.dart, fungsi `_loadMasterData`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/tambah_jadwal_page.dart:105>)

**Fungsi kode:**

```dart
final results = await Future.wait<List<dynamic>>([
  () async {
    try {
      return await MasterDataService.instance.fetchKelas();
    } catch (_) {
      return const <dynamic>[];
    }
  }(),
  () async {
    try {
      return await MasterDataService.instance.fetchMapel();
    } catch (_) {
      return const <dynamic>[];
    }
  }(),
  () async {
    try {
      return await GuruService().fetchAll();
    } catch (_) {
      return const <dynamic>[];
    }
  }(),
]);
```

**Penjelasan kode:**
`Future.wait` menjalankan pemanggilan secara bersamaan. Jika satu data gagal,
fungsi tersebut mengembalikan daftar kosong tanpa menghentikan seluruh proses.

### Pertanyaan 16

**Bagaimana waktu mulai dan selesai dikonversi menjadi menit?**

**Cara menjawab:**
Pemilih waktu menghasilkan `hour` dan `minute`. Aplikasi mengubahnya menjadi
menit sejak tengah malam dengan rumus `hour * 60 + minute`.

**Lokasi kode:**

- [tambah_jadwal_page.dart, fungsi `_pilihWaktu`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/tambah_jadwal_page.dart:185>)

**Fungsi kode:**

```dart
final picked = await showTimePicker(
  context: context,
  initialTime: TimeOfDay(
    hour: menitSaatIni ~/ 60,
    minute: menitSaatIni % 60,
  ),
);

if (picked == null || !mounted) return;
setState(() {
  final menit = picked.hour * 60 + picked.minute;
  if (waktuMulai) {
    _mulaiMenit = menit;
  } else {
    _selesaiMenit = menit;
  }
});
```

**Penjelasan kode:**
Penyimpanan sebagai integer memudahkan pembandingan dan pemeriksaan bentrok.

### Pertanyaan 17

**Bagaimana pemeriksaan bentrok jadwal dilakukan?**

**Cara menjawab:**
Sebelum menyimpan, `_simpan()` memanggil `JadwalService.instance.simpan()`.
Service memeriksa jadwal lain pada periode, hari, dan ruang atau kelas yang sama.
Rentang waktu bentrok jika mulai jadwal baru lebih kecil dari selesai jadwal lama
dan selesai jadwal baru lebih besar dari mulai jadwal lama.

**Lokasi kode:**

- [tambah_jadwal_page.dart, fungsi `_simpan`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/tambah_jadwal_page.dart:248>)
- [jadwal_service.dart, fungsi `_cekBentrok`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/jadwal_service.dart:591>)
- [jadwal_service.dart, fungsi `simpan`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/jadwal_service.dart:355>)

**Fungsi kode:**

```dart
final error = await JadwalService.instance.simpan(
  jadwal,
  kecualiId: widget.jadwal?.id,
);

if (error != null) {
  setState(() => _isSaving = false);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(error)),
  );
  return;
}
```

**Penjelasan kode:**
Parameter `kecualiId` memastikan jadwal lama tidak dianggap bentrok dengan
dirinya sendiri saat mode edit.

---

## 6. Impor Jadwal Excel

### Pertanyaan 18

**Jelaskan alur memilih file Excel hingga jadwal ditampilkan!**

**Cara menjawab:**
`_pilihFileExcel()` membatasi file `.xlsx`, membaca byte, lalu memanggil
`JadwalExcelImporter.parse()`. Hasil pembacaan dikirim ke halaman pratinjau.
Setelah pengguna mengonfirmasi, jadwal diganti melalui
`JadwalService.gantiJadwal()`.

**Lokasi kode:**

- [data_jadwal_page.dart, fungsi `_pilihFileExcel`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/data_jadwal_page.dart:210>)
- [jadwal_excel_importer.dart, fungsi `parse`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/jadwal_excel_importer.dart:57>)
- [pratinjau_impor_jadwal_page.dart, fungsi `_konfirmasiImpor`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/pratinjau_impor_jadwal_page.dart:34>)

**Fungsi kode:**

```dart
final file = await FilePicker.pickFile(
  type: FileType.custom,
  allowedExtensions: const ['xlsx'],
);
if (file == null || !mounted) return;

final bytes = await file.readAsBytes();
final parsed = JadwalExcelImporter.parse(bytes);

final imported = await Navigator.push<int>(
  context,
  MaterialPageRoute(
    builder: (_) => PratinjauImporJadwalPage(
      hasil: parsed,
      namaFile: file.name,
    ),
  ),
);
```

**Penjelasan kode:**
Pratinjau berfungsi sebagai pemeriksaan sebelum data lama diganti. Hasil impor
dikembalikan sebagai jumlah jadwal yang berhasil disimpan.

### Pertanyaan 19

**Apa perbedaan format matriks dan format tabel datar pada Excel?**

**Cara menjawab:**
Format matriks menyusun kelas pada kolom-kolom dan jadwal pada baris hari/jam.
Format tabel datar menyimpan satu jadwal pada satu baris. Parser mencari header
yang sesuai untuk menentukan format yang digunakan.

**Lokasi kode:**

- [jadwal_excel_importer.dart, fungsi `_findMatrixHeader`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/jadwal_excel_importer.dart:79>)
- [jadwal_excel_importer.dart, fungsi `_findFlatHeader`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/jadwal_excel_importer.dart:112>)
- [jadwal_excel_importer.dart, fungsi `_parseFlat`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/jadwal_excel_importer.dart:134>)

**Fungsi kode:**

```dart
final matrixHeader = _findMatrixHeader(rows);
if (matrixHeader != null) {
  return _parseMatrix(entry.key, rows, matrixHeader);
}

final flatHeader = _findFlatHeader(rows);
if (flatHeader != null) {
  return _parseFlat(entry.key, rows, flatHeader);
}

throw const FormatException(
  'Format jadwal tidak dikenali. Pastikan file memiliki '
  'kolom HARI dan JAM.',
);
```

**Penjelasan kode:**
Parser mencoba matriks terlebih dahulu, lalu tabel datar. Jika tidak ada pola
yang dikenali, aplikasi mengirim `FormatException`.

### Pertanyaan 20

**Apa yang terjadi pada jadwal lama setelah impor dikonfirmasi?**

**Cara menjawab:**
Setelah dialog dikonfirmasi, `gantiJadwal()` dipanggil. Service mengganti jadwal
pada tahun ajaran dan semester yang dipilih dengan jadwal baru dari file.

**Lokasi kode:**

- [pratinjau_impor_jadwal_page.dart, fungsi `_konfirmasiImpor`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/jadwal/pratinjau_impor_jadwal_page.dart:34>)
- [jadwal_service.dart, fungsi `gantiJadwal`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/jadwal_service.dart:495>)

**Fungsi kode:**

```dart
final confirmed = await showDialog<bool>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: const Text('Ganti jadwal?'),
    content: Text(
      'Jadwal ${widget.hasil.tahunAjaran} · '
      '${widget.hasil.semester.label} akan diganti.',
    ),
  ),
);
if (confirmed != true || !mounted) return;

final imported = await JadwalService.instance.gantiJadwal(
  tahunAjaran: widget.hasil.tahunAjaran,
  semester: widget.hasil.semester,
  jadwalBaru: widget.hasil.jadwal,
);
```

**Penjelasan kode:**
Pengguna harus menyetujui penggantian. Nilai yang dikembalikan adalah jumlah
jadwal yang berhasil diimpor.

---

## 7. Profil dan Password Admin

### Pertanyaan 21

**Jelaskan alur edit profil admin!**

**Cara menjawab:**
`_editProfile()` membuka halaman edit sambil mengirim profil aktif.
`_save()` melakukan validasi lalu mengirim nama, email, username, dan nomor
telepon ke `AuthService.updateProfile()`.

**Lokasi kode:**

- [admin_profile_page.dart, fungsi `_editProfile`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/profil/admin_profile_page.dart:24>)
- [edit_admin_profile_page.dart, fungsi `_save`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/profil/edit_admin_profile_page.dart:56>)
- [auth_service.dart, fungsi `updateProfile`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/auth_service.dart:216>)

**Fungsi kode:**

```dart
Future<void> _save() async {
  if (!_formKey.currentState!.validate()) return;

  final ok = await AuthService.instance.updateProfile(
    name: _nameController.text.trim(),
    email: _emailController.text.trim(),
    username: _usernameController.text.trim(),
    noHp: _phoneController.text.trim(),
  );

  if (!mounted) return;
  if (!ok) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Gagal menyimpan profil')),
    );
    return;
  }
  Navigator.pop(context, true);
}
```

**Penjelasan kode:**
Teks dibersihkan dengan `trim()` agar spasi awal dan akhir tidak dikirim.
Jika hasil penyimpanan berhasil, halaman edit dikembalikan dengan nilai `true`.

### Pertanyaan 22

**Bagaimana validasi password lama, password baru, dan konfirmasi dilakukan?**

**Cara menjawab:**
Password saat ini wajib diisi. Password baru minimal enam karakter. Konfirmasi
harus sama persis dengan password baru. Baru setelah form valid, aplikasi
mengirim permintaan ke service.

**Lokasi kode:**

- [admin_profile_page.dart, fungsi `_changePassword`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/profil/admin_profile_page.dart:38>)
- [auth_service.dart, fungsi `changePassword`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/auth_service.dart:376>)

**Fungsi kode:**

```dart
validator: (value) =>
    value == null || value.isEmpty
        ? 'Password saat ini wajib diisi'
        : null,

validator: (value) {
  if (value == null || value.length < 6) {
    return 'Password minimal 6 karakter';
  }
  return null;
},

validator: (value) =>
    value != newPasswordController.text
        ? 'Konfirmasi password tidak sama'
        : null,
```

**Penjelasan kode:**
Validasi berada pada masing-masing `TextFormField`. `formKey.currentState!.validate()`
menjalankan seluruh validasi sebelum permintaan dikirim.

### Pertanyaan 23

**Apa yang dilakukan aplikasi jika server menolak perubahan password?**

**Cara menjawab:**
Service mengembalikan `Map` berisi `success` dan `message`. UI memeriksa
`success != true`, menampilkan pesan dari server, dan membiarkan dialog tetap
terbuka.

**Lokasi kode:**

- [auth_service.dart, fungsi `changePassword`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/services/auth_service.dart:376>)
- [admin_profile_page.dart, validasi hasil password](</C:/Users/HYPE%20AMD/madrasahku-app/lib/screens/admin/profil/admin_profile_page.dart:38>)

**Fungsi kode:**

```dart
return {
  'success': res.success,
  'message': res.success
      ? 'Password berhasil diubah.'
      : (res.errorMessage ?? 'Gagal mengubah password.'),
};
```

```dart
if (res['success'] != true) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(res['message'] ??
          'Password saat ini tidak sesuai.'),
    ),
  );
  return;
}
```

**Penjelasan kode:**
UI tidak menutup dialog apabila hasil gagal sehingga pengguna dapat mencoba
kembali atau memperbaiki input.

---

## 8. Model Jadwal

### Pertanyaan 24

**Mengapa waktu jadwal disimpan sebagai jumlah menit sejak tengah malam?**

**Cara menjawab:**
Format menit memudahkan pembandingan untuk pemeriksaan bentrok, pengurutan,
dan konversi ke tampilan jam.

**Lokasi kode:**

- [jadwal_model.dart, field waktu dan fungsi `tampilanWaktu`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/jadwal_model.dart:29>)
- [jadwal_model.dart, fungsi `formatMenit`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/jadwal_model.dart:167>)

**Fungsi kode:**

```dart
final int? mulaiMenit;
final int? selesaiMenit;

String get tampilanWaktu {
  if (mulaiMenit != null && selesaiMenit != null) {
    return '${formatMenit(mulaiMenit!)}'
        '–${formatMenit(selesaiMenit!)}';
  }
  if (jamKe != null && jamKe!.isNotEmpty) {
    return 'Jam $jamKe';
  }
  return 'Waktu belum diatur';
}
```

**Penjelasan kode:**
Integer digunakan untuk perhitungan. Getter mengubah nilai integer menjadi teks
jam atau menampilkan nomor jam bila waktu spesifik tidak tersedia.

### Pertanyaan 25

**Bagaimana jadwal dikonversi ke JSON dan dipulihkan kembali?**

**Cara menjawab:**
`toJson()` mengubah model menjadi `Map` JSON untuk penyimpanan lokal.
`fromJson()` membentuk kembali objek dengan memulihkan enum melalui
`Semester.values.byName()` dan `HariSekolah.values.byName()`.

**Lokasi kode:**

- [jadwal_model.dart, fungsi `toJson`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/jadwal_model.dart:129>)
- [jadwal_model.dart, fungsi `fromJson`](</C:/Users/HYPE%20AMD/madrasahku-app/lib/models/jadwal_model.dart:145>)

**Fungsi kode:**

```dart
Map<String, Object?> toJson() => {
      'id': id,
      'tahunAjaran': tahunAjaran,
      'semester': semester.name,
      'kelas': kelas,
      'hari': hari.name,
      'mulaiMenit': mulaiMenit,
      'selesaiMenit': selesaiMenit,
      'mataPelajaran': mataPelajaran,
      'guru': guru,
      'ruang': ruang,
    };

factory JadwalPelajaran.fromJson(Map<String, dynamic> json) =>
    JadwalPelajaran(
      id: json['id'] as int,
      tahunAjaran: json['tahunAjaran'] as String,
      semester: Semester.values.byName(json['semester'] as String),
      kelas: json['kelas'] as String?,
      hari: HariSekolah.values.byName(json['hari'] as String),
      mulaiMenit: json['mulaiMenit'] as int?,
      selesaiMenit: json['selesaiMenit'] as int?,
      mataPelajaran: json['mataPelajaran'] as String,
      guru: json['guru'] as String,
    );
```

**Penjelasan kode:**
Nama enum disimpan sebagai string agar mudah dibaca dan dipulihkan tanpa
menyimpan objek Dart langsung ke penyimpanan JSON.
