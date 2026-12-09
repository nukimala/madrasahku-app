import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:geolocator/geolocator.dart';
import '../models/presensi_model.dart';
import 'api_client.dart';
import 'auth_service.dart';


/// File ini jadi pusat logic fitur presensi guru.
/// Kalau dosen tanya "logika presensinya di mana?", mulai dari sini.
/// Tanggung jawab utama:
/// - Menyimpan konfigurasi/fallback aturan presensi (QR, radius, jam).
/// - Sinkronisasi aturan terbaru dari web admin (`/attendance/today`).
/// - Validasi QR (`validasiQr`).
/// - Cek lokasi GPS + geofence sekolah (`cekLokasi` / `_cekLokasi`).
/// - Tentukan jenis scan datang/pulang (`jenisScanBerikutnya`).
/// - Tentukan status tepat waktu/terlambat (`statusJikaScanSekarang`).
/// - Simpan presensi ke API check-in/check-out (`simpan`).
/// - Sinkronkan status presensi hari ini dari server (`sinkronkanHariIni`).
/// - Ambil riwayat/rekap presensi (`ambilRiwayatApi`, `ambilRekapAdminApi`).
class PresensiService {
  PresensiService._();
  // Singleton: dipakai di seluruh aplikasi lewat PresensiService.instance.
  static final PresensiService instance = PresensiService._();

  // ===== KONFIGURASI =====
  /// Isi QR yang dicetak di ruang guru (sesuai database / blueprint)
  static const String kodeQr = 'MTS-ALHUDA-ABSENSI-2026-SECURE';

  /// Nilai bawaan bila pengaturan lokasi dari web admin belum tersedia.
  /// Nilai ini hanya dipakai sebagai cadangan; titik aktif selalu diambil
  /// dari pengaturan presensi di panel admin.
  static const double latSekolah = -7.606797;
  static const double lngSekolah = 111.902016;

  /// Radius toleransi bawaan (meter) bila belum diatur di web admin.
  static const double radiusMeter = 20;

  /// Akurasi GPS terburuk yang masih diterima
  static const double akurasiMaksMeter = 50;

  /// Nilai cadangan waktu bila aturan belum sempat diambil dari server.
  /// Nilai aktif selalu berasal dari pengaturan presensi web admin.
  static const int jamMasukFallback = 6 * 60 + 30;
  static const int batasMasukMenitFallback = 7 * 60;
  static const int jamPulangFallback = 14 * 60;
  static const int toleransiMenitFallback = 15;

  /// Jeda minimal antara presensi datang dan presensi pulang (5 menit)
  static const Duration jedaMinimal = Duration(minutes: 5);
  static const bool _abaikanBatasHarian = kDebugMode;

  // ===== DATA CACHE HARIAN =====
  final Map<String, PresensiHarian> _data = {};

  // ===== PENGATURAN LOKASI DARI WEB ADMIN =====
  double _latSekolah = latSekolah;
  double _lngSekolah = lngSekolah;
  double _radiusMeter = radiusMeter;
  bool _mobilePresensiAktif = true;
  int _menitMasuk = jamMasukFallback;
  int _menitBatasTerlambat = batasMasukMenitFallback;
  int _menitPulang = jamPulangFallback;
  int _toleransiMenit = toleransiMenitFallback;
  DateTime? _lokasiDisinkronPada;
  bool _lokasiSedangDimuat = false;

  /// Titik koordinat madrasah yang sedang dipakai (hasil sinkronisasi web).
  double get latitudeSekolah => _latSekolah;
  double get longitudeSekolah => _lngSekolah;

  /// Radius geofence aktif dalam meter.
  double get radiusSekolah => _radiusMeter;

  /// Apakah admin masih mengizinkan presensi lewat aplikasi mobile.
  bool get mobilePresensiAktif => _mobilePresensiAktif;

  /// Jam mulai check-in dari web admin, contoh: "06.30".
  String get jamMasuk => _formatJam(_menitMasuk);

  /// Batas check-in sebelum dinyatakan terlambat, contoh: "06.45".
  String get jamBatasMasuk => _formatJam(_menitBatasTerlambat);

  /// Jam mulai check-out dari web admin, contoh: "14.00".
  String get jamPulang => _formatJam(_menitPulang);

  /// Toleransi keterlambatan dari web admin dalam menit.
  int get toleransiMenit => _toleransiMenit;

  /// Batas keterlambatan dalam menit sejak tengah malam.
  int get batasMasukMenit => _menitBatasTerlambat;

  /// Waktu terakhir pengaturan presensi berhasil disinkronkan dari server.
  DateTime? get lokasiTerakhirDisinkron => _lokasiDisinkronPada;

  String _formatJam(int menit) {
    final aman = menit < 0 ? 0 : (menit > 1439 ? 1439 : menit);
    final jam = (aman ~/ 60).toString().padLeft(2, '0');
    final mnt = (aman % 60).toString().padLeft(2, '0');
    return '$jam.$mnt';
  }

  /// [FUNGSI PENTING] Sinkronisasi aturan presensi dari web admin.
  /// Dipanggil sebelum cek lokasi/simpan agar aplikasi memakai aturan terbaru.
  /// Sumber data: endpoint `GET /attendance/today` (field `rules`).
  /// Aturan yang disinkronkan: jam masuk, batas terlambat, jam pulang,
  /// toleransi, koordinat sekolah, radius geofence, dan status mobile aktif.
  Future<bool> sinkronkanPengaturanPresensi({bool paksa = false}) async {
    if (!paksa &&
        _lokasiDisinkronPada != null &&
        DateTime.now().difference(_lokasiDisinkronPada!) <
            const Duration(minutes: 5)) {
      return true;
    }
    if (ApiClient.instance.accessToken == null) {
      return _lokasiDisinkronPada != null;
    }
    if (_lokasiSedangDimuat) {
      return _lokasiDisinkronPada != null;
    }

    _lokasiSedangDimuat = true;
    try {
      final res = await ApiClient.instance
          .get('/attendance/today')
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () => const ApiResponseData(
              success: false,
              errorMessage: 'Sinkronisasi pengaturan melewati batas waktu.',
              statusCode: 0,
            ),
          );
      if (res.success && res.data != null) {
        _terapkanPengaturanPresensi(res.data);
      }
    } catch (_) {
      // Abaikan: tetap gunakan pengaturan terakhir yang sudah tersimpan.
    } finally {
      _lokasiSedangDimuat = false;
    }

    return _lokasiDisinkronPada != null;
  }

  /// [FUNGSI PENTING] Mapping/terapkan `rules` dari server ke variabel lokal.
  /// Di sini aturan web admin "diterjemahkan" menjadi nilai yang dipakai app
  /// (menit jam masuk/pulang, radius, koordinat, toleransi, mobile_enabled).
  void _terapkanPengaturanPresensi(dynamic data) {
    if (data is! Map) return;

    final rules = data['rules'];
    if (rules is! Map) return;

    // --- Aturan waktu ---
    final masuk = _menitDariJam(rules['check_in_time']);
    if (masuk != null) _menitMasuk = masuk;

    final toleransi = _bilanganBulat(rules['tolerance_minutes']);
    if (toleransi != null && toleransi >= 0 && toleransi <= 24 * 60) {
      _toleransiMenit = toleransi;
    }

    final batas = _menitDariJam(rules['late_limit_time']);
    if (batas != null) {
      _menitBatasTerlambat = batas;
    } else if (masuk != null) {
      // Server lama hanya mengirim jam mulai + toleransi.
      _menitBatasTerlambat = masuk + _toleransiMenit;
    }

    final pulang = _menitDariJam(rules['check_out_time']);
    if (pulang != null) _menitPulang = pulang;

    final mobile = rules['mobile_enabled'];
    if (mobile is bool) {
      _mobilePresensiAktif = mobile;
    } else if (mobile is num) {
      _mobilePresensiAktif = mobile != 0;
    } else if (mobile is String) {
      _mobilePresensiAktif = mobile != '0';
    }

    // Kompatibel dengan server lama yang belum mengirim location_configured.
    final configured = rules['location_configured'];
    final bolehPakaiLokasiServer = configured == null || configured == true;

    if (bolehPakaiLokasiServer) {
      final lat = _angka(rules['school_latitude']);
      final lng = _angka(rules['school_longitude']);
      final radius = _angka(rules['radius_meters']);

      if (lat != null && lat >= -90 && lat <= 90) {
        _latSekolah = lat;
      }
      if (lng != null && lng >= -180 && lng <= 180) {
        _lngSekolah = lng;
      }
      if (radius != null && radius > 0 && radius <= 5000) {
        _radiusMeter = radius;
      }
    }

    _lokasiDisinkronPada = DateTime.now();
  }

  /// Ubah "06:30" atau "06:30:00" menjadi jumlah menit sejak tengah malam.
  int? _menitDariJam(dynamic value) {
    if (value == null) return null;
    final bagian = value.toString().trim().split(':');
    if (bagian.length < 2) return null;
    final jam = int.tryParse(bagian[0]);
    final menit = int.tryParse(bagian[1]);
    if (jam == null || menit == null) return null;
    if (jam < 0 || jam > 23 || menit < 0 || menit > 59) return null;
    return jam * 60 + menit;
  }

  int? _bilanganBulat(dynamic value) {
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  double? _angka(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Ubah timestamp dari server menjadi waktu lokal perangkat.
  ///
  /// Server menyimpan waktu dalam UTC (mis. `2026-12-04T00:30:00Z`) sehingga
  /// jika ditampilkan apa adanya jamnya akan mundur 7 jam dari WIB. Semua
  /// timestamp presensi dari API harus dinormalisasi ke waktu lokal dulu.
  DateTime? _waktuLokal(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  String _key(String guru, DateTime t) => '$guru|${t.year}-${t.month}-${t.day}';

  PresensiHarian? hariIni(String guru) => _data[_key(guru, DateTime.now())];

  List<Map<String, dynamic>> ambilRekapLokal() {
    return _data.values.map((presensi) {
      return {
        'teacher_name': presensi.guru,
        'attendance_date':
            '${presensi.tanggal.year}-${presensi.tanggal.month.toString().padLeft(2, '0')}-${presensi.tanggal.day.toString().padLeft(2, '0')}',
        'check_in_at': presensi.jamDatang?.toIso8601String(),
        'check_out_at': presensi.jamPulang?.toIso8601String(),
        'mapel': 'Umum',
        'kelas': 'Semua Kelas',
      };
    }).toList();
  }

  /// Menentukan scan berikutnya: belum ada log => DATANG, sudah ada => PULANG.
  JenisScan jenisScanBerikutnya(String guru) {
    final p = hariIni(guru);
    return (p == null || p.logs.isEmpty) ? JenisScan.datang : JenisScan.pulang;
  }

  /// Cek batas harian: true jika sudah 2 scan (datang + pulang).
  bool sudahLengkap(String guru) {
    if (_abaikanBatasHarian) return false;
    final p = hariIni(guru);
    return p != null && p.logs.length >= 2;
  }

  /// Format sisa jeda, contoh: "4 menit 30 detik".
  String formatSisa(Duration d) {
    final menit = d.inMinutes;
    final detik = d.inSeconds % 60;
    if (menit == 0) return '$detik detik';
    return '$menit menit $detik detik';
  }

  /// Apakah [waktu] sudah melewati batas jam masuk dari web admin.
  bool terlambatPada(DateTime waktu) {
    final lokal = waktu.toLocal();
    return lokal.hour * 60 + lokal.minute > batasMasukMenit;
  }

  /// Apakah jendela waktu untuk [jenis] sudah dibuka sesuai pengaturan web.
  bool jendelaTerbuka(JenisScan jenis, {DateTime? waktu}) {
    final t = (waktu ?? DateTime.now()).toLocal();
    final menit = t.hour * 60 + t.minute;
    return jenis == JenisScan.datang
        ? menit >= _menitMasuk
        : menit >= _menitPulang;
  }

  /// Pesan ketika jendela presensi belum dibuka.
  String pesanJendelaBelumDibuka(JenisScan jenis) {
    return jenis == JenisScan.datang
        ? 'Presensi datang baru dibuka pukul ${_formatJam(_menitMasuk)} WIB.'
        : 'Presensi pulang baru dibuka pukul ${_formatJam(_menitPulang)} WIB.';
  }

  /// Ambil status kehadiran hari ini untuk ditampilkan di UI (home/konfirmasi).
  /// Prioritas: status non-hadir dari server/admin, lalu hitung tepat waktu/terlambat dari jam datang.
  /// Return null jika belum ada status/presensi.
  StatusPresensi? statusKehadiran(String guru) {
    final p = hariIni(guru);
    if (p == null) return null;

    // Status non-hadir (izin, sakit, dinas, alpa) dari server/admin
    // diprioritaskan walau ada log presensi.
    if (p.status.nonHadir) return p.status;

    if (p.logs.isNotEmpty) {
      return terlambatPada(p.logs.first.waktu)
          ? StatusPresensi.terlambat
          : StatusPresensi.tepatWaktu;
    }

    return p.status == StatusPresensi.belumPresensi ? null : p.status;
  }

  /// Petakan status dari server ke status yang dipakai aplikasi.
  StatusPresensi _statusDariServer(String statusStr, DateTime? jamIn) {
    if (statusStr.contains('izin')) return StatusPresensi.izin;
    if (statusStr.contains('sakit')) return StatusPresensi.sakit;
    if (statusStr.contains('dinas')) return StatusPresensi.dinasLuar;
    if (statusStr.contains('alpa')) return StatusPresensi.alpa;

    if (jamIn != null) {
      return terlambatPada(jamIn)
          ? StatusPresensi.terlambat
          : StatusPresensi.tepatWaktu;
    }
    if (statusStr.contains('terlambat')) return StatusPresensi.terlambat;
    if (statusStr.contains('tepat') || statusStr.contains('hadir')) {
      return StatusPresensi.tepatWaktu;
    }
    return StatusPresensi.belumPresensi;
  }

  /// Hitung status jika guru melakukan scan sekarang (dipakai di halaman konfirmasi).
  /// Jika belum ada status hari ini, ditentukan dari jam sekarang vs batas masuk.
  StatusPresensi statusJikaScanSekarang(String guru) {
    final status = statusKehadiran(guru);
    if (status != null) return status;
    return terlambatPada(DateTime.now())
        ? StatusPresensi.terlambat
        : StatusPresensi.tepatWaktu;
  }

  /// Sisa waktu tunggu sebelum boleh scan lagi (null = boleh).
  Duration? sisaJeda(String guru) {
    final p = hariIni(guru);
    if (p == null || p.logs.isEmpty) return null;
    final selisih = DateTime.now().difference(p.logs.last.waktu);
    return selisih >= jedaMinimal ? null : jedaMinimal - selisih;
  }

  /// [FUNGSI PENTING] Validasi QR presensi.
  /// QR dianggap valid hanya jika isinya sama persis dengan token resmi sekolah.
  bool validasiQr(String? raw) {
    return raw != null && raw.trim() == kodeQr;
  }

  /// [FUNGSI PENTING] Cek lokasi guru sebelum konfirmasi/simpan presensi.
  /// Langkahnya: sinkronkan aturan admin -> pastikan mobile presensi aktif ->
  /// jalankan pemeriksaan GPS/geofence (`_cekLokasi`) dengan timeout aman.
  Future<HasilLokasi> cekLokasi() async {
    // Pastikan titik & radius mengikuti pengaturan terbaru dari web admin.
    await sinkronkanPengaturanPresensi();

    if (!_mobilePresensiAktif) {
      return HasilLokasi.gagal(
        'Presensi melalui aplikasi sedang dinonaktifkan oleh admin madrasah.',
      );
    }

    try {
      return await _cekLokasi().timeout(
        const Duration(seconds: 12),
        onTimeout: () => HasilLokasi.gagal(
          'Pemeriksaan lokasi melewati 12 detik. Pastikan GPS dan izin lokasi aktif, lalu coba lagi.',
        ),
      );
    } catch (e) {
      return HasilLokasi.gagal('Gagal memeriksa lokasi: $e');
    }
  }

  /// [FUNGSI PENTING] Validasi lokasi fisik (anti kecurangan dasar).
  /// Cek yang dilakukan:
  /// 1) GPS/lokasi perangkat harus aktif.
  /// 2) Izin lokasi harus diberikan.
  /// 3) Ambil posisi GPS akurasi tinggi.
  /// 4) Tolak fake GPS (`isMocked`).
  /// 5) Tolak akurasi buruk (> `akurasiMaksMeter`).
  /// 6) Hitung jarak ke titik sekolah; harus <= radius geofence.
  Future<HasilLokasi> _cekLokasi() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return HasilLokasi.gagal(
        'GPS belum aktif. Nyalakan lokasi lalu coba lagi.',
      );
    }

    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied ||
        izin == LocationPermission.deniedForever) {
      return HasilLokasi.gagal('Izin lokasi ditolak. Aktifkan di pengaturan.');
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );

    if (pos.isMocked) {
      return HasilLokasi.gagal('Lokasi palsu (fake GPS) terdeteksi.');
    }
    if (pos.accuracy > akurasiMaksMeter) {
      return HasilLokasi.gagal(
        'Sinyal GPS lemah (akurasi ${pos.accuracy.round()} m). '
        'Coba lagi di tempat terbuka.',
      );
    }

    final jarak = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      _latSekolah,
      _lngSekolah,
    );

    if (jarak > _radiusMeter) {
      return HasilLokasi.gagal(
        'Anda ${jarak.round()} m dari sekolah (maks ${_radiusMeter.round()} m).',
        jarakMeter: jarak,
      );
    }

    return HasilLokasi(
      valid: true,
      pesan: 'Berada di lingkungan sekolah',
      jarakMeter: jarak,
      latitude: pos.latitude,
      longitude: pos.longitude,
    );
  }

  /// [FUNGSI PALING PENTING] Simpan presensi ke server.
  /// Urutan validasi sebelum kirim API:
  /// - lokasi harus valid, QR valid, sesi login/token ada
  /// - tolak jika status hari ini non-hadir (izin/sakit/dinas/alpa)
  /// - tolak jika sudah lengkap (datang+pulang) atau masih dalam jeda minimal
  /// - tolak jika belum masuk jendela waktu check-in/check-out
  /// Lalu tentukan endpoint:
  /// - belum pernah datang => POST `/attendance/check-in`
  /// - sudah datang        => POST `/attendance/check-out`
  Future<HasilSimpan> simpan(
    String guru,
    HasilLokasi lokasi, {
    required String qrToken,
  }) async {
    if (!lokasi.valid) {
      return HasilSimpan(berhasil: false, pesan: lokasi.pesan);
    }
    if (!validasiQr(qrToken)) {
      return const HasilSimpan(
        berhasil: false,
        pesan: 'QR presensi tidak valid. Scan ulang QR resmi sekolah.',
      );
    }
    final accessToken = ApiClient.instance.accessToken;
    if (accessToken == null || accessToken.trim().isEmpty) {
      return const HasilSimpan(
        berhasil: false,
        pesan: 'Sesi online tidak tersedia. Login kembali saat internet aktif.',
      );
    }
    final statusHariIni = statusKehadiran(guru);
    if (statusHariIni != null && statusHariIni.nonHadir) {
      return HasilSimpan(
        berhasil: false,
        pesan:
            'Status presensi hari ini tercatat ${statusHariIni.label}. '
            'Presensi tidak perlu dilakukan.',
      );
    }
    if (sudahLengkap(guru)) {
      return const HasilSimpan(
        berhasil: false,
        pesan: 'Presensi hari ini sudah lengkap (datang dan pulang).',
      );
    }
    final sisa = sisaJeda(guru);
    if (sisa != null) {
      return HasilSimpan(
        berhasil: false,
        pesan: 'Tunggu ${formatSisa(sisa)} sebelum presensi pulang.',
      );
    }

    final jenis = jenisScanBerikutnya(guru);
    if (!jendelaTerbuka(jenis)) {
      return HasilSimpan(
        berhasil: false,
        pesan: pesanJendelaBelumDibuka(jenis),
      );
    }

    final status = statusJikaScanSekarang(guru);
    final now = DateTime.now();

    final endpoint = jenis == JenisScan.datang
        ? '/attendance/check-in'
        : '/attendance/check-out';

    try {
      final res = await ApiClient.instance.post(
        endpoint,
        body: {
          'qr_token': qrToken.trim(),
          'latitude': lokasi.latitude ?? _latSekolah,
          'longitude': lokasi.longitude ?? _lngSekolah,
          'note': 'Presensi via Aplikasi Madrasahku Mobile',
        },
      );

      if (!res.success) {
        return HasilSimpan(
          berhasil: false,
          pesan: res.errorMessage ?? 'Gagal mencatat presensi di server.',
        );
      }

      // Simpan status server ke cache agar alur scan berikutnya tetap konsisten.
      final p = _data.putIfAbsent(
        _key(guru, now),
        () => PresensiHarian(guru: guru, tanggal: now),
      );
      if (jenis == JenisScan.datang) p.status = status;
      p.logs.add(
        ScanLog(
          waktu: now,
          latitude: lokasi.latitude ?? _latSekolah,
          longitude: lokasi.longitude ?? _lngSekolah,
          jarakMeter: lokasi.jarakMeter ?? 0,
        ),
      );

      final serverMsg = (res.data is Map && res.data['message'] != null)
          ? res.data['message'].toString()
          : null;
      return HasilSimpan(
        berhasil: true,
        jenis: jenis,
        pesan:
            serverMsg ??
            (jenis == JenisScan.datang
                ? 'Presensi datang berhasil dicatat di server!'
                : 'Presensi pulang berhasil dicatat di server!'),
      );
    } catch (e) {
      return HasilSimpan(
        berhasil: false,
        pesan: 'Gagal terhubung ke server: $e',
      );
    }
  }

  /// [FUNGSI PENTING] Sinkronkan status presensi hari ini dari server ke cache lokal.
  /// Dipakai saat buka home/scan agar status "sudah datang/belum pulang/non-hadir"
  /// di aplikasi sesuai data database.
  /// Sumber: `GET /attendance/today`.
  Future<void> sinkronkanHariIni() async {
    if (ApiClient.instance.accessToken == null) return;
    try {
      final res = await ApiClient.instance.get('/attendance/today');
      if (res.success && res.data is Map<String, dynamic>) {
        final d = res.data as Map<String, dynamic>;

        // Simpan titik koordinat & radius terbaru dari pengaturan web admin.
        _terapkanPengaturanPresensi(d);

        final att = d['daily_attendance'] ?? d['today_attendance'];
        final guru = AuthService.instance.currentTeacherName ?? 'Guru';
        final now = DateTime.now();

        if (att is Map<String, dynamic>) {
          final statusStr = (att['status'] ?? '').toString().toLowerCase();
          final jamIn = _waktuLokal(att['check_in_at']);
          final jamOut = _waktuLokal(att['check_out_at']);

          final status = _statusDariServer(statusStr, jamIn);
          final p = PresensiHarian(guru: guru, tanggal: now, status: status);

          if (jamIn != null) {
            p.logs.add(
              ScanLog(
                waktu: jamIn,
                latitude: _latSekolah,
                longitude: _lngSekolah,
                jarakMeter: 0,
              ),
            );
          }

          if (jamOut != null) {
            p.logs.add(
              ScanLog(
                waktu: jamOut,
                latitude: _latSekolah,
                longitude: _lngSekolah,
                jarakMeter: 0,
              ),
            );
          }

          _data[_key(guru, now)] = p;
        }
      }
    } catch (_) {}
  }

  /// Ambil status presensi hari ini langsung dari API `/attendance/today`
  Future<Map<String, dynamic>> ambilPresensiHariIniApi() async {
    final res = await ApiClient.instance.get('/attendance/today');
    if (res.success && res.data != null) {
      return {'success': true, 'data': res.data};
    }
    return {
      'success': false,
      'message': res.errorMessage ?? 'Gagal memuat status.',
    };
  }

  /// Ambil riwayat presensi bulanan dari API `/attendance/history` (untuk rekap guru).
  Future<List<dynamic>> ambilRiwayatApi({int? bulan, int? tahun}) async {
    final now = DateTime.now();
    final b = (bulan ?? now.month).toString().padLeft(2, '0');
    final t = (tahun ?? now.year).toString();
    final query = {'month': '$t-$b'};

    final res = await ApiClient.instance.get(
      '/attendance/history',
      queryParams: query,
    );

    if (res.success && res.data != null) {
      if (res.data['items'] is List) return res.data['items'];
      if (res.data['history'] is List) return res.data['history'];
    }
    return [];
  }

  /// Ambil rekapitulasi presensi admin dari API `/attendance/recap`
  Future<List<dynamic>> ambilRekapAdminApi({
    String? month,
    DateTime? startDate,
    DateTime? endDate,
    String? mapel,
    String? kelas,
  }) async {
    final query = <String, String>{};
    if (month != null && month.isNotEmpty && month != 'semua') {
      query['month'] = month;
    }
    if (startDate != null) {
      query['start_date'] =
          '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
    }
    if (endDate != null) {
      query['end_date'] =
          '${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
    }
    if (mapel != null && mapel.isNotEmpty && mapel != 'Semua Mapel') {
      query['mapel'] = mapel;
    }
    if (kelas != null && kelas.isNotEmpty && kelas != 'Semua Kelas') {
      query['kelas'] = kelas;
    }

    try {
      final res = await ApiClient.instance.get(
        '/attendance/recap',
        queryParams: query.isNotEmpty ? query : null,
      );

      if (res.success && res.data != null) {
        if (res.data is List) return res.data as List;
        if (res.data is Map && res.data['data'] is List) {
          return res.data['data'] as List;
        }
        if (res.data is Map && res.data['items'] is List) {
          return res.data['items'] as List;
        }
      }
    } catch (_) {}

    return [];
  }
}
