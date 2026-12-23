import 'package:flutter/material.dart';

import '../../models/jadwal_model.dart';
import '../../models/presensi_model.dart';
import '../../services/auth_service.dart';
import '../../services/jadwal_service.dart';
import '../../services/presensi_service.dart';
import '../../services/tugas_service.dart';

import '../../utilis/app_colors.dart';
import '../../utilis/app_text_style.dart';

import '../../widgets/guru_bottom_nav.dart';

import 'jadwal/jadwal_guru_page.dart';
import 'materi/materi_guru_page.dart';
import 'tugas/tugas_guru_page.dart';
import 'profile/profil_guru_page.dart';
import 'presensi/presensi_scan_page.dart';

class GuruHomePage extends StatefulWidget {
  const GuruHomePage({super.key});

  @override
  State<GuruHomePage> createState() => _GuruHomePageState();
}

class _GuruHomePageState extends State<GuruHomePage> {
  int _currentIndex = 0;
  int _tabTick = 0;

  static const Color _green = Color(0xFF219653);

  int _tugasPerluDinilai = 0;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  // Jadwal ditampilkan segera setelah dimuat
  Future<void> _muatData() async {
    try {
      await JadwalService.instance.ambilJadwalApi();
    } catch (_) {}
    if (mounted) setState(() {});

    try {
      await PresensiService.instance.sinkronkanHariIni();
    } catch (_) {}
    if (mounted) setState(() {});

    try {
      final tugas = await TugasService.instance.ambilDaftarTugas();
      if (mounted) setState(() => _tugasPerluDinilai = tugas.length);
    } catch (_) {}
  }

  // Mengganti halaman melalui navbar.
  void _changePage(int index) {
    setState(() {
      _currentIndex = index;
      _tabTick++;
    });
    if (index == 0) {
      _muatData();
    }
  }

  // Membuka halaman jadwal lengkap.
  Future<void> _openJadwal() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const JadwalGuruPage()),
    );

    if (mounted) {
      setState(() {});
    }
  }

  /// Buka halaman scan presensi guru.
  /// Setelah kembali dari halaman scan/konfirmasi, data presensi hari ini
  /// disinkronkan lagi agar kartu status di beranda langsung ter-update.
  Future<void> _openPresensi() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const PresensiScanPage()),
    );

    try {
      await PresensiService.instance.sinkronkanHariIni();
    } catch (_) {}
    if (mounted) {
      setState(() {});
    }
  }

  // Format jam presensi.
  String _jam(DateTime? waktu) {
    if (waktu == null) return '--.--';

    // Timestamp dari server bisa dalam UTC; tampilkan sesuai waktu lokal (WIB)
    // agar jam presensi sama dengan jam asli di perangkat.
    final lokal = waktu.toLocal();
    return '${lokal.hour.toString().padLeft(2, '0')}.'
        '${lokal.minute.toString().padLeft(2, '0')}';
  }

  /// Menyusun teks status presensi untuk kartu di beranda
  String _teksStatusPresensi() {
    final guru = AuthService.instance.currentTeacherName ?? '';

    final presensi = PresensiService.instance.hariIni(guru);

    if (presensi == null) {
      return 'Belum presensi';
    }

    if (presensi.logs.isEmpty) {
      final status = PresensiService.instance.statusKehadiran(guru);
      if (status == null || status == StatusPresensi.belumPresensi) {
        return 'Belum presensi';
      }
      return 'Tidak perlu presensi hari ini';
    }

    return 'Datang ${_jam(presensi.jamDatang)} · '
        'Pulang ${_jam(presensi.jamPulang)}';
  }

  /// Badge visual status presensi (ikon + warna + label) untuk kartu beranda.
  Widget _badgeKehadiran(StatusPresensi status) {
    final (IconData ikon, Color warna) = switch (status) {
      StatusPresensi.tepatWaktu => (Icons.check_circle, _green),
      StatusPresensi.terlambat => (
        Icons.access_time_filled,
        const Color(0xFFB45309),
      ),
      StatusPresensi.izin => (
        Icons.assignment_turned_in,
        const Color(0xFF1D4ED8),
      ),
      StatusPresensi.sakit => (Icons.local_hospital, const Color(0xFFBE185D)),
      StatusPresensi.dinasLuar => (Icons.work, const Color(0xFF0F766E)),
      StatusPresensi.alpa => (Icons.cancel, const Color(0xFFB91C1C)),
      StatusPresensi.belumPresensi => (Icons.help_outline, Colors.grey),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 12, color: warna),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: warna,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayIndex = DateTime.now().weekday - 1;

    final todaySchedules =
        todayIndex >= 0 && todayIndex < HariSekolah.values.length
        ? JadwalService.instance.jadwalGuru(
            tahunAjaran: JadwalService.tahunAjaranTersedia.first,
            semester: Semester.ganjil,
            guru: AuthService.instance.currentTeacherName ?? '',
            hari: HariSekolah.values[todayIndex],
          )
        : <JadwalPelajaran>[];

    // Semua halaman navbar berada dalam satu IndexedStack.
    final pages = [
      _buildHomeContent(todaySchedules),
      MateriGuruPage(refreshTick: _tabTick),
      TugasGuruPage(refreshTick: _tabTick),
      const ProfilGuruPage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),

      body: SafeArea(
        top: false,
        child: IndexedStack(index: _currentIndex, children: pages),
      ),

      bottomNavigationBar: GuruBottomNav(
        currentIndex: _currentIndex,
        onTap: _changePage,
      ),
    );
  }

  // =====================================================
  // HALAMAN HOME
  // =====================================================

  Widget _buildHomeContent(List<JadwalPelajaran> todaySchedules) {
    return RefreshIndicator(
      onRefresh: _muatData,
      color: const Color(0xFF157A4F),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _buildHeader(),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: -56,
                  child: _buildPresensiCard(),
                ),
              ],
            ),
            const SizedBox(height: 68),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Aktivitas mengajar.
                  Text(
                    'Aktivitas Mengajar',
                    style: AppTextStyle.headingSmall.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1F2937),
                    ),
                  ),

                  const SizedBox(height: 12),

                  _buildAktivitas(jumlahJadwal: todaySchedules.length),

                  const SizedBox(height: 24),

                  // Jadwal pelajaran hari ini.
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Jadwal Pelajaran',
                          style: AppTextStyle.headingSmall.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                      ),

                      GestureDetector(
                        onTap: _openJadwal,
                child: const Text(
                  'Lihat semua',
                  style: TextStyle(
                    color: _green,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (todaySchedules.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Belum ada jadwal mengajar hari ini.',
                style: AppTextStyle.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),

          ...todaySchedules.map(
            (jadwal) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _JadwalCard(
                jam: jadwal.tampilanWaktu,
                mapel: jadwal.mataPelajaran,
                kelas: jadwal.tampilanLokasi.isEmpty
                    ? 'Kelas/ruang tidak dicantumkan'
                    : jadwal.tampilanLokasi,
                status: 'Mengajar',
              ),
            ),
          ),
        ],
      ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // HEADER GURU
  // =====================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF157A4F), Color(0xFF22A06B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 114),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.mosque_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'MadrasahKu',
                    style: AppTextStyle.headingSmall.copyWith(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 28,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assalamu’alaikum,',
                          style: AppTextStyle.bodySmall.copyWith(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AuthService.instance.currentTeacherName ?? 'Guru',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.headingSmall.copyWith(
                            fontSize: 17,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Guru',
                            style: AppTextStyle.bodySmall.copyWith(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // KARTU PRESENSI
  // =====================================================

  Widget _buildPresensiCard() {
    final statusKehadiran = PresensiService.instance.statusKehadiran(
      AuthService.instance.currentTeacherName ?? '',
    );

    return Container(
      width: double.infinity,
      height: 152,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F8A5B), Color(0xFFD4A024)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF157A4F).withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),

      child: Stack(
        children: [
          // Judul dan status presensi.
          Positioned(
            left: 16,
            top: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Presensi Hari Ini',
                  style: AppTextStyle.headingSmall.copyWith(
                    color: AppColors.white,
                    fontSize: 15,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  _teksStatusPresensi(),
                  style: AppTextStyle.bodySmall.copyWith(
                    color: AppColors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                if (statusKehadiran != null) ...[
                  const SizedBox(height: 6),
                  _badgeKehadiran(statusKehadiran),
                ],
              ],
            ),
          ),

          // Badge aktif.
          Positioned(
            right: 12,
            top: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Aktif',
                style: TextStyle(
                  color: _green,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          // Tombol mulai presensi.
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _openPresensi,
                child: const SizedBox(
                  height: 48,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_camera, size: 18, color: Colors.orange),

                      SizedBox(width: 8),

                      Text(
                        'Mulai Presensi',
                        style: TextStyle(
                          color: _green,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // AKTIVITAS MENGAJAR
  // =====================================================

  Widget _buildAktivitas({required int jumlahJadwal}) {
    return Row(
      children: [
        Expanded(
          child: _AktivitasCard(
            icon: Icons.calendar_month_outlined,
            jumlah: '$jumlahJadwal',
            label: 'jadwal hari ini',
            onTap: _openJadwal,
          ),
        ),

        const SizedBox(width: 16),

        Expanded(
          child: _AktivitasCard(
            icon: Icons.assignment_turned_in_outlined,
            jumlah: '$_tugasPerluDinilai',
            label: 'Tugas Perlu Dinilai',
            onTap: () => _changePage(2),
          ),
        ),
      ],
    );
  }
}

// =========================================================
// WIDGET KARTU AKTIVITAS
// =========================================================

class _AktivitasCard extends StatelessWidget {
  final IconData icon;
  final String jumlah;
  final String label;
  final VoidCallback onTap;

  const _AktivitasCard({
    required this.icon,
    required this.jumlah,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          height: 120,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 30, color: const Color(0xFF219653)),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jumlah,
                    style: AppTextStyle.headingSmall.copyWith(fontSize: 18),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.bodySmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// WIDGET KARTU JADWAL
// =========================================================

class _JadwalCard extends StatelessWidget {
  final String jam;
  final String mapel;
  final String kelas;
  final String status;

  const _JadwalCard({
    required this.jam,
    required this.mapel,
    required this.kelas,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.description, size: 32, color: Color(0xFF219653)),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(jam, style: AppTextStyle.bodySmall.copyWith(fontSize: 11)),

                const SizedBox(height: 2),

                Text(
                  mapel,
                  style: AppTextStyle.headingSmall.copyWith(fontSize: 15),
                ),

                const SizedBox(height: 2),

                Text(
                  kelas,
                  style: AppTextStyle.bodySmall.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              style: const TextStyle(
                color: Color(0xFF219653),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}