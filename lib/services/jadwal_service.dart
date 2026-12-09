import 'dart:convert'; // Mengubah data lokal ke dan dari format JSON.

import 'package:shared_preferences/shared_preferences.dart'; // Penyimpanan lokal sederhana.

import '../models/jadwal_model.dart'; // Model jadwal, hari sekolah, dan semester.
import 'api_client.dart'; // Klien untuk mengakses endpoint jadwal di server.

// Mengelola jadwal dari server dan penyimpanan lokal perangkat.
class JadwalService {
  // Cegah pembuatan instance layanan dari luar kelas.
  JadwalService._();

  // Gunakan satu instance layanan selama aplikasi berjalan.
  static final JadwalService instance = JadwalService._();
  // Kunci untuk menyimpan daftar jadwal lokal dalam format JSON.
  static const _storageKey = 'jadwal_pelajaran_v1';
  // Kunci untuk menyimpan tahun ajaran tambahan secara lokal.
  static const _schoolYearsStorageKey = 'jadwal_tahun_ajaran_v1';

  // Pilihan tahun ajaran bawaan yang tersedia pada aplikasi.
  static const tahunAjaranTersedia = ['2026/2027', '2027/2028'];
  // Contoh kelas bawaan untuk kondisi data server belum tersedia.
  static const daftarKelas = ['7', '8A', '8B', '8C', '9A', '9B', '9C'];
  // Contoh mata pelajaran bawaan untuk pilihan formulir.
  static const daftarMapel = [
    'Al-Qur’an Hadis',
    'Akidah Akhlak',
    'Fikih',
    'Sejarah Kebudayaan Islam (SKI)',
    'Bahasa Arab',
    'Pendidikan Pancasila',
    'Bahasa Indonesia',
    'Matematika',
    'Ilmu Pengetahuan Alam (IPA)',
    'Ilmu Pengetahuan Sosial (IPS)',
    'Bahasa Inggris',
    'Seni Budaya',
    'Pendidikan Jasmani, Olahraga, dan Kesehatan (PJOK)',
    'Informatika/Keterampilan',
  ];
  // Contoh nama guru bawaan untuk kondisi data server belum tersedia.
  static const daftarGuru = [
    'M. Abdul Haris J., S.Pd.I',
    'Drs. Said',
    'Sulijadi, MM',
    'Drs. Sarmin',
    'M. Musthofa, S.Pd.I',
    'Farid Kurniawan N, SH',
    'Subiyatin, S.Si.',
    'Lilik Rahmawati., S.Pd.',
    'Agus Setiawan., S.Pd.',
    'Setyo Jatmiko., S.Pd.',
    'Sodikin Muslimin., S.Pd.',
    'Ulfatul Khumaydah, S.H.I',
    'Siti Amiroh, S.Pd.I',
    'Agus Budi Irawan., S.Pd.',
    'Siti Munfarida,S.Pd.I',
    'Faridatun Nikmah, S.Pd.I',
    'Intan Rosiana devi, S.Pd.',
    'Nur Fuad, MA',
    'Oktavia U.K, S.Pd',
    'Nurul Chofifah, S.Pd',
    'M. Syaban Wulana, S.Pd',
    'Winda Triyana, S.Pd',
    'Nopi Purwanti, S.Pd',
    'Kumala Azizatul L., S.Pd',
    'Titik Yuliati, S.Pd',
  ];
  /// Daftar ruang diambil dinamis dari [daftarKelas] agar sinkron dengan
  /// kolom `kelas.ruangan` dan `jadwal.ruangan` di database (`Ruang Kelas 7`, dst.).
  /// Setiap nama kelas diubah menjadi nama ruang yang sesuai.
  static List<String> get daftarRuang =>
      daftarKelas.map((kelas) => 'Ruang Kelas $kelas').toList();

  // Cache jadwal lokal yang digunakan saat mode tanpa server.
  final List<JadwalPelajaran> _jadwal = [];
  // Cache jadwal yang terakhir diterima dari API.
  final List<JadwalPelajaran> _jadwalApi = [];
  // Tahun ajaran tambahan yang disimpan pengguna.
  final Set<String> _tahunAjaranTambahan = {};
  // ID berikutnya untuk jadwal yang dibuat di penyimpanan lokal.
  int _nextId = 1;
  // Menandakan apakah data lokal sudah selesai dimuat.
  bool _loaded = false;

  // Jadwal yang terakhir dimuat dari API.
  List<JadwalPelajaran> get jadwalApi => _jadwalApi;

  // Gabungkan tahun bawaan, tambahan, dan yang ditemukan pada jadwal.
  List<String> get daftarTahunAjaran => {
    ...tahunAjaranTersedia,
    ..._tahunAjaranTambahan,
    ..._jadwal.map((item) => item.tahunAjaran),
    ..._jadwalApi.map((item) => item.tahunAjaran),
  }.toList()..sort(_compareSchoolYear);

  // Gunakan jumlah dari API jika tersedia, selain itu hitung data lokal.
  int get jumlahJadwalTersimpan =>
      _jadwalApi.isNotEmpty ? _jadwalApi.length : _jadwal.length;

  /// Memuat jadwal dan tahun ajaran dari penyimpanan lokal satu kali.
  Future<void> load() async {
    // Hindari membaca ulang data jika sudah pernah dimuat.
    if (_loaded) return;

    // Ambil akses ke penyimpanan key-value perangkat.
    final preferences = await SharedPreferences.getInstance();
    // Pulihkan tahun ajaran tambahan yang pernah disimpan.
    _tahunAjaranTambahan.addAll(
      preferences.getStringList(_schoolYearsStorageKey) ?? const [],
    );
    // Ambil JSON jadwal tersimpan, jika ada.
    final stored = preferences.getString(_storageKey);
    if (stored != null && stored.isNotEmpty) {
      // Uraikan JSON dan pastikan struktur utamanya berupa daftar.
      final decoded = jsonDecode(stored);
      if (decoded is! List) {
        throw const FormatException('Data jadwal tersimpan tidak valid.');
      }
      // Bentuk ulang daftar jadwal dari data lokal.
      _jadwal
        ..clear()
        ..addAll(
          decoded.map(
            (item) => JadwalPelajaran.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          ),
        );
      // Tentukan ID berikutnya agar tidak bertabrakan dengan data yang ada.
      _nextId = _jadwal.fold<int>(
        1,
        (next, item) => item.id >= next ? item.id + 1 : next,
      );
    }
    // Tandai data sudah dimuat setelah seluruh proses berhasil.
    _loaded = true;
  }

  /// Memvalidasi dan menyimpan tahun ajaran tambahan secara lokal.
  Future<bool> tambahTahunAjaran(String tahunAjaran) async {
    // Pastikan data layanan sudah dimuat sebelum mengakses cache.
    _ensureLoaded();
    // Hilangkan spasi sebelum memeriksa format tahun ajaran.
    final normalized = tahunAjaran.trim();
    // Tahun ajaran harus terdiri dari dua tahun empat digit.
    final match = RegExp(r'^(\d{4})/(\d{4})$').firstMatch(normalized);
    if (match == null) {
      throw const FormatException('Gunakan format tahun ajaran YYYY/YYYY.');
    }

    // Uraikan tahun mulai dan selesai dari teks yang valid.
    final tahunMulai = int.parse(match.group(1)!);
    final tahunSelesai = int.parse(match.group(2)!);
    if (tahunSelesai != tahunMulai + 1) {
      throw const FormatException(
        'Tahun ajaran harus mencakup dua tahun berurutan, misalnya 2028/2029.',
      );
    }
    // Beri hasil false jika tahun ajaran sudah tersedia.
    if (daftarTahunAjaran.contains(normalized)) return false;

    // Siapkan daftar baru sebelum menulisnya ke penyimpanan.
    final updatedYears = {..._tahunAjaranTambahan, normalized};
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setStringList(
      _schoolYearsStorageKey,
      updatedYears.toList()..sort(_compareSchoolYear),
    );
    if (!saved) {
      // Laporkan kegagalan penyimpanan agar tidak dianggap berhasil.
      throw StateError('Tahun ajaran tidak berhasil disimpan.');
    }
    // Perbarui cache hanya setelah penyimpanan berhasil.
    _tahunAjaranTambahan
      ..clear()
      ..addAll(updatedYears);
    return true;
  }

  /// Backend sudah memfilter berdasarkan guru/siswa yang login (lewat token).
  /// Mengambil jadwal akun aktif dari API dan mengurutkannya berdasarkan waktu.
  Future<List<JadwalPelajaran>> ambilJadwalApi({int? hari}) async {
    // Minta paling banyak 100 data dan tambahkan filter hari jika diberikan.
    final params = <String, String>{'per_page': '100'};
    if (hari != null) params['day'] = hari.toString();

    // Kirim permintaan jadwal dengan parameter yang sudah disiapkan.
    final res = await ApiClient.instance.get('/schedules', queryParams: params);

    if (res.success && res.data != null && res.data['schedules'] is List) {
      // Ubah data JSON menjadi model jadwal.
      final list = res.data['schedules'] as List;
      final result = list.map((item) => _parseJadwalJson(item)).toList();
      result.sort(_compareTime);
      // Perbarui cache API agar pemanggil lain memakai hasil terbaru.
      _jadwalApi
        ..clear()
        ..addAll(result);
      return result;
    }

    // Gagal (token habis / offline): kosongkan agar jadwal akun sebelumnya
    // tidak ikut tampil pada akun yang baru login.
    _jadwalApi.clear();
    // Berikan cache kosong ketika API gagal atau tidak mengembalikan jadwal.
    return _jadwalApi;
  }

  /// Mengubah satu objek JSON server menjadi model jadwal aplikasi.
  JadwalPelajaran _parseJadwalJson(dynamic json) {
    // Ubah teks waktu HH:mm menjadi jumlah menit sejak tengah malam.
    int parseMenit(String? timeStr) {
      if (timeStr == null || !timeStr.contains(':')) return 0;
      final parts = timeStr.split(':');
      return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
    }

    // Cocokkan nama atau angka hari dari API ke enum hari aplikasi.
    HariSekolah parseHari(dynamic h) {
      final str = h.toString().toLowerCase();
      if (str.contains('senin') || str == '1') return HariSekolah.senin;
      if (str.contains('selasa') || str == '2') return HariSekolah.selasa;
      if (str.contains('rabu') || str == '3') return HariSekolah.rabu;
      if (str.contains('kamis') || str == '4') return HariSekolah.kamis;
      if (str.contains('jumat') || str == '5') return HariSekolah.jumat;
      return HariSekolah.sabtu;
    }

    // Baca nama kelas dari bentuk respons API yang didukung.
    final className = json['class'] is Map
        ? json['class']['name']?.toString()
        : (json['class_name'] ?? json['kelas'])?.toString();

    // Baca nama mata pelajaran dari bentuk respons API yang didukung.
    final subjectName = json['subject'] is Map
        ? json['subject']['name']?.toString()
        : (json['subject_name'] ?? json['mapel'])?.toString();

    // Baca kode mata pelajaran jika tersedia.
    final subjectCode = json['subject'] is Map
        ? json['subject']['code']?.toString()
        : json['subject_code']?.toString();

    // Baca nama guru, termasuk ketika namanya berada di objek user.
    final guruName = json['teacher'] is Map
        ? (json['teacher']['name'] ?? json['teacher']['user']?['name'])
            ?.toString()
        : (json['teacher_name'] ?? json['guru'])?.toString();

    // Simpan semester dalam huruf kecil untuk membandingkan format respons.
    final semesterStr = json['semester']?.toString().toLowerCase();

    // Bentuk model dengan nilai API dan nilai bawaan jika ada yang tidak tersedia.
    return JadwalPelajaran(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      tahunAjaran: json['academic_year']?.toString() ?? '2026/2027',
      semester: (semesterStr == '2' || semesterStr == 'genap')
          ? Semester.genap
          : Semester.ganjil,
      kelas: className,
      hari: parseHari(json['day_name'] ?? json['day_of_week']),
      mulaiMenit: parseMenit(json['start_time']?.toString()),
      selesaiMenit: parseMenit(json['end_time']?.toString()),
      mataPelajaran: subjectName ?? '',
      kodeMapel: subjectCode,
      guru: guruName ?? '',
      ruang: (json['room'] ?? json['ruangan'])?.toString(),
    );
  }

  /// Mengambil jadwal untuk satu periode, lalu mengurutkannya menurut hari dan waktu.
  List<JadwalPelajaran> semuaJadwal({
    required String tahunAjaran,
    required Semester semester,
  }) {
    // Utamakan hasil API jika ada; jika tidak, gunakan jadwal lokal.
    final source = _jadwalApi.isNotEmpty ? _jadwalApi : _jadwal;
    return source
        .where(
          (item) =>
              item.tahunAjaran == tahunAjaran && item.semester == semester,
        )
        .toList()
      ..sort(_compareTime);
  }

  /// Memfilter jadwal periode berdasarkan kelas dan, jika ada, hari.
  List<JadwalPelajaran> jadwalKelas({
    required String tahunAjaran,
    required Semester semester,
    required String kelas,
    HariSekolah? hari,
  }) => semuaJadwal(tahunAjaran: tahunAjaran, semester: semester)
      .where(
        (item) => item.kelas == kelas && (hari == null || item.hari == hari),
      )
      .toList();

  /// Mengambil jadwal untuk guru tertentu atau jadwal akun guru dari API.
  List<JadwalPelajaran> jadwalGuru({
    required String tahunAjaran,
    required Semester semester,
    required String guru,
    HariSekolah? hari,
  }) {
    // Data API sudah difilter backend berdasarkan guru yang login (token),
    if (_jadwalApi.isNotEmpty) {
      // Jika memakai API, gunakan jadwal yang sudah difilter server.
      return _jadwalApi
          .where((item) => hari == null || item.hari == hari)
          .toList()
        ..sort(_compareTime);
    }

    // Pada data lokal, cocokkan nama guru dan filter hari opsional.
    return semuaJadwal(tahunAjaran: tahunAjaran, semester: semester)
        .where(
          (item) =>
              item.guru.split('/').map((nama) => nama.trim()).contains(guru) &&
              (hari == null || item.hari == hari),
        )
        .toList();
  }

  /// Jadwal siswa berdasarkan hari (dari API live)
  List<JadwalPelajaran> jadwalSiswa({HariSekolah? hari}) {
    // Saring jadwal API sesuai hari jika filter diberikan.
    return _jadwalApi
        .where((item) => hari == null || item.hari == hari)
        .toList()
      ..sort(_compareTime);
  }

  // Ubah menit sejak tengah malam menjadi format waktu HH:mm:ss untuk API.
  String _formatJam(int menit) {
    final h = (menit ~/ 60).toString().padLeft(2, '0');
    final m = (menit % 60).toString().padLeft(2, '0');
    return '$h:$m:00';
  }

  // Ubah enum hari menjadi nomor hari yang diminta endpoint API.
  int _hariToInt(HariSekolah h) => switch (h) {
        HariSekolah.senin => 1,
        HariSekolah.selasa => 2,
        HariSekolah.rabu => 3,
        HariSekolah.kamis => 4,
        HariSekolah.jumat => 5,
        HariSekolah.sabtu => 6,
      };

  /// Menyimpan perubahan jadwal ke server atau penyimpanan lokal.
  Future<String?> simpan(JadwalPelajaran jadwal, {int? kecualiId}) async {
    // Pastikan data lokal siap sebelum memeriksa atau menyimpan jadwal.
    _ensureLoaded();
    // Susun format data yang diperlukan endpoint jadwal.
    final body = {
      'kelas': jadwal.kelas ?? '',
      'mapel': jadwal.mataPelajaran,
      'guru': jadwal.guru,
      'day_of_week': _hariToInt(jadwal.hari),
      'start_time': _formatJam(jadwal.mulaiMenit ?? 420),
      'end_time': _formatJam(jadwal.selesaiMenit ?? 480),
      if (jadwal.ruang != null && jadwal.ruang!.isNotEmpty) 'ruang': jadwal.ruang,
    };

    // Perbarui jadwal di server jika ID yang diedit berasal dari API.
    if (kecualiId != null && _jadwalApi.any((j) => j.id == kecualiId)) {
      final res = await ApiClient.instance.put('/schedules/$kecualiId', body: body);
      if (!res.success) {
        // Kembalikan pesan kegagalan agar halaman dapat menampilkannya.
        return res.errorMessage ?? 'Gagal memperbarui jadwal di server.';
      }
      // Sinkronkan cache setelah perubahan di server.
      await ambilJadwalApi();
      return null;
    }

    // Kirim jadwal baru ke server jika sesi API memiliki token.
    if (ApiClient.instance.accessToken != null && ApiClient.instance.accessToken!.isNotEmpty) {
      final res = await ApiClient.instance.post('/schedules', body: body);
      if (!res.success) {
        // Kembalikan pesan kegagalan penyimpanan server.
        return res.errorMessage ?? 'Gagal menyimpan jadwal ke server.';
      }
      // Sinkronkan daftar dari server setelah jadwal berhasil dibuat.
      await ambilJadwalApi();
      return null;
    }

    // Buat salinan dengan ID lokal dan periksa bentrok waktu.
    final saved = jadwal.copyWith(id: kecualiId ?? _nextId);
    final error = _cekBentrok(saved, kecualiId: kecualiId);
    if (error != null) return error;

    // Tambahkan jadwal baru atau ganti jadwal lokal dengan ID yang sama.
    final schedules = [..._jadwal];
    final index = schedules.indexWhere((item) => item.id == saved.id);
    if (index == -1) {
      schedules.add(saved);
    } else {
      schedules[index] = saved;
    }
    // Simpan daftar lokal dan majukan ID untuk jadwal baru.
    await _save(schedules);
    if (kecualiId == null) _nextId++;
    return null;
  }

  /// Menghapus jadwal dari sumber data yang menyimpan ID tersebut.
  Future<void> hapus(int id) async {
    // Pastikan data lokal sudah tersedia.
    _ensureLoaded();
    // Hapus dari server jika ID berada pada cache API.
    if (_jadwalApi.any((j) => j.id == id)) {
      await ApiClient.instance.delete('/schedules/$id');
      await ambilJadwalApi();
      return;
    }

    // Buat daftar lokal baru tanpa jadwal yang dipilih.
    final schedules = _jadwal.where((item) => item.id != id).toList();
    // Tidak perlu menyimpan ulang jika ID tidak ditemukan.
    if (schedules.length == _jadwal.length) return;
    await _save(schedules);
  }

  /// Menghapus semua jadwal yang tersimpan secara lokal.
  Future<int> hapusSemua() async {
    // Pastikan data lokal sudah tersedia.
    _ensureLoaded();
    // Simpan jumlah sebelum daftar dikosongkan.
    final deleted = _jadwal.length;
    // Hindari operasi tulis jika memang tidak ada jadwal.
    if (deleted == 0) return 0;
    // Simpan daftar kosong lalu kembalikan jumlah yang dihapus.
    await _save([]);
    return deleted;
  }

  /// Menyalin jadwal dari satu hari ke hari lain untuk kelas dan periode yang sama.
  Future<JadwalSalinHasil> salinHari({
    required String tahunAjaran,
    required Semester semester,
    required String kelas,
    required HariSekolah dariHari,
    required HariSekolah keHari,
  }) async {
    // Pastikan sumber data lokal sudah dimuat.
    _ensureLoaded();
    // Tidak ada pekerjaan jika hari sumber dan tujuan sama.
    if (dariHari == keHari) {
      return const JadwalSalinHasil(tersalin: 0, dilewati: 0);
    }

    // Ambil semua jadwal sumber untuk kelas, hari, dan periode yang dipilih.
    final sources = jadwalKelas(
      tahunAjaran: tahunAjaran,
      semester: semester,
      kelas: kelas,
      hari: dariHari,
    );
    // Siapkan daftar baru dan penghitung hasil penyalinan.
    final schedules = [..._jadwal];
    var nextId = _nextId;
    var copied = 0;
    var skipped = 0;

    for (final item in sources) {
      // Salin jadwal ke hari tujuan menggunakan ID baru.
      final candidate = item.copyWith(id: nextId, hari: keHari);
      // Lewati salinan yang berbenturan dengan jadwal yang sudah ada.
      if (_cekBentrok(candidate, jadwalTerdaftar: schedules) != null) {
        skipped++;
        continue;
      }
      // Tambahkan jadwal valid dan majukan penghitung ID.
      schedules.add(candidate);
      nextId++;
      copied++;
    }

    if (copied > 0) {
      // Simpan perubahan hanya jika ada jadwal yang berhasil disalin.
      await _save(schedules);
      _nextId = nextId;
    }
    // Kembalikan jumlah jadwal tersalin dan yang dilewati.
    return JadwalSalinHasil(tersalin: copied, dilewati: skipped);
  }

  /// Mengganti semua jadwal dalam satu periode dengan daftar hasil impor.
  Future<int> gantiJadwal({
    required String tahunAjaran,
    required Semester semester,
    required List<JadwalPelajaran> jadwalBaru,
  }) async {
    // Pastikan cache lokal siap sebelum memproses penggantian.
    _ensureLoaded();
    // Tolak impor kosong agar jadwal tersimpan tidak terhapus tanpa pengganti.
    if (jadwalBaru.isEmpty) {
      throw const FormatException('Tidak ada jadwal valid untuk diimpor.');
    }
    // Pastikan semua jadwal impor sesuai periode yang akan diganti.
    if (jadwalBaru.any(
      (item) => item.tahunAjaran != tahunAjaran || item.semester != semester,
    )) {
      throw const FormatException(
        'Periode jadwal impor tidak sesuai dengan pilihan.',
      );
    }

    // Jika ada sesi server, kirim setiap jadwal impor sebagai data baru.
    if (ApiClient.instance.accessToken != null &&
        ApiClient.instance.accessToken!.isNotEmpty) {
      var synced = 0;
      for (final item in jadwalBaru) {
        // Ubah satu jadwal ke bentuk data yang diminta API.
        final res = await ApiClient.instance.post(
          '/schedules',
          body: {
            'kelas': item.kelas ?? '',
            'mapel': item.mataPelajaran,
            'guru': item.guru,
            'day_of_week': _hariToInt(item.hari),
            'start_time': _formatJam(item.mulaiMenit ?? 420),
            'end_time': _formatJam(item.selesaiMenit ?? 480),
            if (item.ruang != null && item.ruang!.isNotEmpty)
              'ruang': item.ruang,
          },
        );
        // Hitung hanya jadwal yang berhasil diterima server.
        if (res.success) synced++;
      }
      // Perbarui cache dari server setelah semua permintaan selesai.
      await ambilJadwalApi();
      return synced;
    }

    // Hapus jadwal lokal hanya pada periode yang akan diganti.
    final schedules = _jadwal
        .where(
          (item) =>
              item.tahunAjaran != tahunAjaran || item.semester != semester,
        )
        .toList();
    // Berikan ID lokal baru untuk setiap jadwal hasil impor.
    var nextId = _nextId;
    for (final item in jadwalBaru) {
      schedules.add(item.copyWith(id: nextId++));
    }

    // Simpan tahun ajaran dan jadwal lokal yang sudah diganti.
    _tahunAjaranTambahan.add(tahunAjaran);
    await _save(schedules);
    _nextId = nextId;
    return jadwalBaru.length;
  }

  /// Menulis tahun ajaran dan daftar jadwal ke penyimpanan perangkat.
  Future<void> _save(List<JadwalPelajaran> schedules) async {
    // Buka penyimpanan key-value perangkat.
    final preferences = await SharedPreferences.getInstance();
    // Simpan daftar tahun ajaran tambahan secara terurut.
    final savedYears = await preferences.setStringList(
      _schoolYearsStorageKey,
      _tahunAjaranTambahan.toList()..sort(_compareSchoolYear),
    );
    if (!savedYears) {
      // Laporkan kegagalan penyimpanan tahun ajaran.
      throw StateError('Daftar tahun ajaran tidak berhasil disimpan.');
    }
    // Ubah semua jadwal menjadi JSON dan simpan secara lokal.
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(schedules.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      // Laporkan kegagalan penyimpanan jadwal.
      throw StateError('Jadwal tidak berhasil disimpan ke perangkat.');
    }
    // Perbarui cache hanya setelah kedua data berhasil disimpan.
    _jadwal
      ..clear()
      ..addAll(schedules);
  }

  /// Memeriksa bentrok waktu jadwal dengan jadwal lain pada periode yang sama.
  String? _cekBentrok(
    JadwalPelajaran jadwal, {
    int? kecualiId,
    List<JadwalPelajaran>? jadwalTerdaftar,
  }) {
    // Tolak jadwal jika waktu selesai tidak lebih akhir dari waktu mulai.
    if (jadwal.mulaiMenit != null &&
        jadwal.selesaiMenit != null &&
        jadwal.selesaiMenit! <= jadwal.mulaiMenit!) {
      return 'Jam selesai harus setelah jam mulai.';
    }

    // Periksa setiap jadwal yang tersimpan atau daftar yang diberikan pemanggil.
    for (final existing in jadwalTerdaftar ?? _jadwal) {
      // Lewati jadwal yang dikecualikan, beda periode/hari, atau tidak punya waktu.
      if (existing.id == kecualiId ||
          existing.tahunAjaran != jadwal.tahunAjaran ||
          existing.semester != jadwal.semester ||
          existing.hari != jadwal.hari ||
          jadwal.mulaiMenit == null ||
          jadwal.selesaiMenit == null ||
          existing.mulaiMenit == null ||
          existing.selesaiMenit == null) {
        continue;
      }

      // Dua rentang waktu berbenturan jika saling tumpang tindih.
      final overlaps =
          jadwal.mulaiMenit! < existing.selesaiMenit! &&
          existing.mulaiMenit! < jadwal.selesaiMenit!;
      if (!overlaps) continue;

      // Cegah satu kelas memiliki dua jadwal pada waktu yang sama.
      if (jadwal.kelas != null &&
          jadwal.kelas == existing.kelas &&
          jadwal.kelas!.isNotEmpty) {
        return 'Kelas ${jadwal.kelas} sudah memiliki jadwal pada waktu tersebut.';
      }
      // Cegah guru mengajar dua jadwal secara bersamaan.
      if (jadwal.guru == existing.guru) {
        return '${jadwal.guru} sudah mengajar pada waktu tersebut.';
      }
      // Cegah ruang yang sama dipakai dua jadwal bersamaan.
      if (jadwal.ruang != null &&
          jadwal.ruang == existing.ruang &&
          jadwal.ruang!.isNotEmpty) {
        return '${jadwal.ruang} sedang digunakan pada waktu tersebut.';
      }
    }

    // Null menandakan jadwal tidak berbenturan dengan jadwal lain.
    return null;
  }

  // Pastikan load() selesai sebelum metode yang memakai data lokal dijalankan.
  void _ensureLoaded() {
    if (!_loaded) {
      throw StateError('JadwalService.load() harus selesai sebelum digunakan.');
    }
  }

  // Urutkan jadwal berdasarkan hari, waktu, jam pelajaran, lalu nama mapel.
  static int _compareTime(JadwalPelajaran a, JadwalPelajaran b) {
    // Bandingkan posisi hari terlebih dahulu.
    final dayOrder = a.hari.index.compareTo(b.hari.index);
    if (dayOrder != 0) return dayOrder;
    // Bandingkan waktu mulai jika tersedia pada kedua jadwal.
    if (a.mulaiMenit != null && b.mulaiMenit != null) {
      return a.mulaiMenit!.compareTo(b.mulaiMenit!);
    }
    // Jika tidak ada waktu, gunakan nomor jam pelajaran bila tersedia.
    if (a.jamKe != null && b.jamKe != null) {
      final aPeriod = int.tryParse(a.jamKe!);
      final bPeriod = int.tryParse(b.jamKe!);
      if (aPeriod != null && bPeriod != null) {
        return aPeriod.compareTo(bPeriod);
      }
      // Jika nomor jam bukan angka, bandingkan teksnya.
      return a.jamKe!.compareTo(b.jamKe!);
    }
    // Gunakan nama mata pelajaran sebagai urutan terakhir.
    return a.mataPelajaran.compareTo(b.mataPelajaran);
  }

  // Urutkan tahun ajaran berdasarkan tahun mulai jika formatnya dapat dibaca.
  static int _compareSchoolYear(String a, String b) {
    final aStart = int.tryParse(a.split('/').first);
    final bStart = int.tryParse(b.split('/').first);
    if (aStart != null && bStart != null) return aStart.compareTo(bStart);
    return a.compareTo(b);
  }
}

// Ringkasan jumlah jadwal yang berhasil disalin dan yang dilewati.
class JadwalSalinHasil {
  // Banyak jadwal yang berhasil ditambahkan.
  final int tersalin;
  // Banyak jadwal yang dilewati karena berbenturan.
  final int dilewati;

  // Membuat hasil penyalinan dengan kedua jumlah tersebut.
  const JadwalSalinHasil({required this.tersalin, required this.dilewati});
}