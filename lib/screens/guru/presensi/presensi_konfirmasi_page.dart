import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../models/presensi_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/presensi_service.dart';
import '../../../utilis/app_colors.dart';
import '../../../utilis/app_text_style.dart';

enum _StatusCek { ok, peringatan, gagal }

class _ItemCek {
  final String label;
  final _StatusCek status;
  const _ItemCek(this.label, this.status);
}

/// Halaman ini menampilkan hasil validasi sebelum presensi disimpan:
/// - identitas guru
/// - peta + jarak posisi guru ke titik sekolah
/// - status cek (lokasi/waktu/data)
/// - aturan jam dari web admin
/// Tombol simpan hanya aktif jika semua syarat valid.
class PresensiKonfirmasiPage extends StatefulWidget {
  final HasilLokasi lokasi;
  final String qrToken;
  const PresensiKonfirmasiPage({
    super.key,
    required this.lokasi,
    required this.qrToken,
  });

  @override
  State<PresensiKonfirmasiPage> createState() => _PresensiKonfirmasiPageState();
}

class _PresensiKonfirmasiPageState extends State<PresensiKonfirmasiPage> {
  static const Color _green = Color(0xFF219653);
  bool _menyimpan = false;

  String get _guru => AuthService.instance.currentTeacherName ?? 'Guru';

  /// [FUNGSI PENTING] Aksi tombol "Presensi Datang/Pulang Sekarang".
  /// Memanggil service `simpan()` (validasi akhir + POST API check-in/out).
  /// Jika sukses, kembali ke halaman awal (beranda guru).
  Future<void> _simpan() async {
    setState(() => _menyimpan = true);
    final hasil = await PresensiService.instance.simpan(
      _guru,
      widget.lokasi,
      qrToken: widget.qrToken,
    );
    if (!mounted) return;
    setState(() => _menyimpan = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(hasil.pesan),
          backgroundColor: hasil.berhasil ? _green : Colors.red,
        ),
      );

    if (hasil.berhasil) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = PresensiService.instance;
    final lokasi = widget.lokasi;
    final jenis = service.jenisScanBerikutnya(_guru);
    final status = service.statusJikaScanSekarang(_guru);
    final statusNonHadir = status.nonHadir;
    final sisaJeda = service.sisaJeda(_guru);
    final lengkap = service.sudahLengkap(_guru);
    final jendelaTerbuka = service.jendelaTerbuka(jenis);
    final alasanJendela = jendelaTerbuka
        ? null
        : service.pesanJendelaBelumDibuka(jenis);

    final cek = <_ItemCek>[
      _ItemCek(
        'Berada di Lokasi',
        lokasi.valid ? _StatusCek.ok : _StatusCek.gagal,
      ),
      if (statusNonHadir)
        _ItemCek(
          status.label,
          status == StatusPresensi.alpa
              ? _StatusCek.gagal
              : _StatusCek.peringatan,
        )
      else if (jenis == JenisScan.datang)
        _ItemCek(
          status == StatusPresensi.tepatWaktu ? 'Tepat Waktu' : 'Terlambat',
          status == StatusPresensi.tepatWaktu
              ? _StatusCek.ok
              : _StatusCek.peringatan,
        )
      else
        const _ItemCek('Sudah Presensi Datang', _StatusCek.ok),
      const _ItemCek('Data Sesuai', _StatusCek.ok),
    ];

    final bisaSimpan =
        lokasi.valid &&
        !lengkap &&
        sisaJeda == null &&
        jendelaTerbuka &&
        !_menyimpan &&
        !statusNonHadir;
    final labelTombol = statusNonHadir
        ? 'Presensi Tidak Diperlukan'
        : jenis == JenisScan.datang
        ? 'Presensi Datang Sekarang'
        : 'Presensi Pulang Sekarang';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: Column(
        children: [
          // Header gradien hijau melengkung
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF157A4F), Color(0xFF22A06B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 18),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Konfirmasi Presensi',
                      style: AppTextStyle.headingSmall.copyWith(
                        fontSize: 19,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              _kartu(
                child: Text(
                  _guru,
                  style: AppTextStyle.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _kartuLokasi(lokasi),
              const SizedBox(height: 24),
              Text(
                'Deskripsi',
                style: AppTextStyle.headingSmall.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 10),
              _kartu(child: Column(children: cek.map(_barisCek).toList())),
              const SizedBox(height: 12),
              _kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aturan Waktu dari Madrasah',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _barisAturan(
                      Icons.login,
                      'Check-in mulai',
                      service.jamMasuk,
                    ),
                    const SizedBox(height: 6),
                    _barisAturan(
                      Icons.schedule,
                      'Batas terlambat',
                      service.jamBatasMasuk,
                    ),
                    const SizedBox(height: 6),
                    _barisAturan(
                      Icons.logout,
                      'Check-out mulai',
                      service.jamPulang,
                    ),
                  ],
                ),
              ),
              if (statusNonHadir) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF93C5FD)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 18,
                        color: Color(0xFF1D4ED8),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Status presensi hari ini tercatat ${status.label}. '
                          'Presensi melalui aplikasi tidak diperlukan.',
                          style: const TextStyle(
                            color: Color(0xFF1E3A8A),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (status == StatusPresensi.terlambat) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 18,
                        color: Color(0xFFB45309),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          jenis == JenisScan.datang
                              ? 'Anda terlambat. Presensi datang seharusnya '
                                    'dilakukan paling lambat pukul '
                                    '${service.jamBatasMasuk} WIB.'
                              : 'Anda tercatat terlambat datang. Presensi '
                                    'seharusnya dilakukan paling lambat pukul '
                                    '${service.jamBatasMasuk} WIB.',
                          style: const TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!lokasi.valid ||
                  sisaJeda != null ||
                  lengkap ||
                  alasanJendela != null) ...[
                const SizedBox(height: 12),
                Text(
                  lengkap
                      ? 'Presensi hari ini sudah lengkap (datang dan pulang).'
                      : (alasanJendela ??
                            (!lokasi.valid
                                ? lokasi.pesan
                                : 'Tunggu ${service.formatSisa(sisaJeda!)} sebelum presensi pulang.')),
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: bisaSimpan ? _simpan : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFD1D5DB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _menyimpan
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          labelTombol,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
        ],
      ),
    );
  }

  Widget _barisAturan(IconData ikon, String label, String nilai) {
    return Row(
      children: [
        Icon(ikon, size: 16, color: _green),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
        Text(
          nilai,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _kartu({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33CDC9C5),
            blurRadius: 15,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  /// Widget peta lokasi presensi.
  /// Menampilkan: peta OSM, radius sekolah (geofence), marker sekolah, marker posisi guru.
  /// Bagian ini membantu dosen melihat bukti validasi lokasi secara visual.
  Widget _kartuLokasi(HasilLokasi lokasi) {
    final service = PresensiService.instance;
    final sekolah = LatLng(service.latitudeSekolah, service.longitudeSekolah);

    final posisi = lokasi.latitude != null && lokasi.longitude != null
        ? LatLng(lokasi.latitude!, lokasi.longitude!)
        : null;

    final warna = lokasi.valid ? _green : Colors.red;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warna.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                lokasi.valid ? Icons.location_on : Icons.location_off,
                size: 24,
                color: warna,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lokasi.jarakMeter != null
                      ? 'Anda berada ${lokasi.jarakMeter!.round()} m dari titik sekolah'
                      : 'Lokasi tidak terbaca',
                  style: AppTextStyle.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: warna,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 170,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: posisi ?? sekolah,
                  initialZoom: 18,
                  minZoom: 5,
                  maxZoom: 19,
                ),
                children: [
                  // Peta OpenStreetMap
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.aplikasimadrasahku',
                  ),

                  // Radius lokasi sekolah
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: sekolah,
                        radius: service.radiusSekolah,
                        useRadiusInMeter: true,
                        color: _green.withOpacity(0.12),
                        borderColor: _green,
                        borderStrokeWidth: 1,
                      ),
                    ],
                  ),

                  // Marker lokasi sekolah dan guru
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: sekolah,
                        width: 75,
                        height: 65,
                        child: const Column(
                          children: [
                            Icon(Icons.school, color: Colors.green, size: 32),
                            Text(
                              'Sekolah',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (posisi != null)
                        Marker(
                          point: posisi,
                          width: 75,
                          height: 65,
                          child: const Column(
                            children: [
                              Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 36,
                              ),
                              Text(
                                'Posisi Anda',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  // Atribusi OpenStreetMap
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('© OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            lokasi.pesan,
            textAlign: TextAlign.center,
            style: AppTextStyle.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisCek(_ItemCek item) {
    final (IconData ikon, Color warna) = switch (item.status) {
      _StatusCek.ok => (Icons.check_circle, _green),
      _StatusCek.peringatan => (Icons.error, Colors.orange),
      _StatusCek.gagal => (Icons.cancel, Colors.red),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(ikon, color: warna, size: 22),
          const SizedBox(width: 14),
          Text(
            item.label,
            style: AppTextStyle.bodyMedium.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
