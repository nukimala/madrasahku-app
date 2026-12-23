import 'package:flutter/material.dart';

import '../../utilis/app_colors.dart';
import '../../utilis/app_text_style.dart';
import '../../services/auth_service.dart';
import '../../services/guru_service.dart';
import '../../services/master_data_service.dart';
import '../../services/presensi_service.dart';
import '../../services/siswa_service.dart';
import '../auth/login_page.dart';
import 'kelas/data_kelas_page.dart';
import 'guru/data_guru_page.dart';
import 'mapel/data_mapel_page.dart';
import 'jadwal/data_jadwal_page.dart';
import 'profil/admin_profile_page.dart';
import 'siswa/data_siswa_page.dart';
import 'rekap_presensi_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  bool _isLoadingStats = true;
  int _totalGuru = 0;
  int _totalSiswa = 0;
  int _totalKelas = 0;
  int _hadirHariIni = 0;
  int _izinSakitHariIni = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() => _isLoadingStats = true);
    }

    try {
      final now = DateTime.now();
      final results = await Future.wait<dynamic>([
        GuruService().fetchAll().catchError((_) => <dynamic>[]),
        SiswaService().fetchAll().catchError((_) => <dynamic>[]),
        MasterDataService.instance.fetchKelas().catchError((_) => <dynamic>[]),
        PresensiService.instance
            .ambilRekapAdminApi(startDate: now, endDate: now)
            .catchError((_) => <dynamic>[]),
      ]);

      final gurus = results[0] as List;
      final siswas = results[1] as List;
      final kelas = results[2] as List;
      final presensi = results[3] as List;

      int hadir = 0;
      int izinSakit = 0;
      for (final item in presensi) {
        if (item is Map) {
          final status = (item['status'] ?? '').toString().toLowerCase();
          if (status == 'hadir') {
            hadir++;
          } else if (status == 'izin' || status == 'sakit') {
            izinSakit++;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _totalGuru = gurus.length;
        _totalSiswa = siswas.length;
        _totalKelas = kelas.length;
        _hadirHariIni = hadir;
        _izinSakitHariIni = izinSakit;
        _isLoadingStats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingStats = false);
    }
  }

  Future<void> _openProfile() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const AdminProfilePage()),
    );
    if (mounted) setState(() {});
  }

  void _logout() {
    AuthService.instance.logout();
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = AuthService.instance.adminProfile;

    final belumAbsen = (_totalGuru - _hadirHariIni - _izinSakitHariIni)
        .clamp(0, _totalGuru);
    final persenHadir =
        _totalGuru > 0 ? (_hadirHariIni / _totalGuru).clamp(0.0, 1.0) : 0.0;
    final persenText = (_totalGuru > 0 ? (persenHadir * 100).round() : 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        color: const Color(0xFF157A4F),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header + Banner overlapping
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(bottom: 68),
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
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Brand row
                          Row(
                            children: [
                              const Icon(
                                Icons.mosque_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'MadrasahKu',
                                style: AppTextStyle.headingSmall.copyWith(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Profile & Logout row
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: _openProfile,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 2,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.2,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.45,
                                              ),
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Assalamu’alaikum,',
                                                style: AppTextStyle.bodySmall
                                                    .copyWith(
                                                      fontSize: 12,
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.85,
                                                          ),
                                                    ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                profile.namaLengkap,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyle.headingSmall
                                                    .copyWith(
                                                      fontSize: 16,
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.18),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  'Admin',
                                                  style: AppTextStyle.bodySmall
                                                      .copyWith(
                                                        fontSize: 11,
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: _logout,
                                icon: const Icon(Icons.logout, size: 16),
                                label: const Text('Logout'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.55),
                                  ),
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.12,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(0, 36),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Overlapping Hero Banner
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: -44,
                  child: Container(
                    height: 100,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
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
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Kelola madrasah dengan mudah,\n'
                        'semua dalam satu aplikasi. ✨',
                        style: AppTextStyle.headingSmall.copyWith(
                          color: AppColors.white,
                          fontSize: 15,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 62),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ringkasan Data
                  Text(
                    'Ringkasan Data',
                    style: AppTextStyle.headingSmall.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Total Guru',
                          value: _isLoadingStats ? '...' : '$_totalGuru',
                          icon: Icons.groups_rounded,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          label: 'Total Siswa',
                          value: _isLoadingStats ? '...' : '$_totalSiswa',
                          icon: Icons.school_rounded,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          label: 'Total Kelas',
                          value: _isLoadingStats ? '...' : '$_totalKelas',
                          icon: Icons.account_balance_rounded,
                          color: const Color(0xFF0D9488),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  Text(
                    'Menu Utama',
                    style: AppTextStyle.headingSmall.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Menu utama (3x2)
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 108,
                        ),
                    children: [
                      _MenuItem(
                        title: 'Data Guru',
                        icon: Icons.person_outline_rounded,
                        color: const Color(0xFF16A34A),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DataGuruPage(),
                          ),
                        ),
                      ),
                      _MenuItem(
                        title: 'Data Siswa',
                        icon: Icons.school_outlined,
                        color: const Color(0xFF2563EB),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DataSiswaPage(),
                          ),
                        ),
                      ),
                      _MenuItem(
                        title: 'Data Kelas',
                        icon: Icons.meeting_room_outlined,
                        color: const Color(0xFF0D9488),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DataKelasPage(),
                          ),
                        ),
                      ),
                      _MenuItem(
                        title: 'Mata Pelajaran',
                        icon: Icons.menu_book_outlined,
                        color: const Color(0xFFD97706),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DataMapelPage(),
                          ),
                        ),
                      ),
                      _MenuItem(
                        title: 'Jadwal',
                        icon: Icons.calendar_month_outlined,
                        color: const Color(0xFF4F46E5),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DataJadwalPage(),
                          ),
                        ),
                      ),
                      _MenuItem(
                        title: 'Rekap Presensi',
                        icon: Icons.fact_check_outlined,
                        color: const Color(0xFF0284C7),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RekapPresensiPage(),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Kartu Presensi Guru Hari Ini
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Presensi Guru Hari Ini',
                              style: AppTextStyle.headingSmall.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                            InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RekapPresensiPage(),
                                ),
                              ),
                              child: Text(
                                'Lihat Rekap >',
                                style: AppTextStyle.bodySmall.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF157A4F),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isLoadingStats
                              ? 'Memuat data presensi...'
                              : '$_hadirHariIni / $_totalGuru Guru Hadir ($persenText%)',
                          style: AppTextStyle.bodySmall.copyWith(
                            fontSize: 12.5,
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _isLoadingStats ? 0.0 : persenHadir,
                            minHeight: 8,
                            backgroundColor: const Color(0xFFE5E7EB),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF16A34A),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _StatusPill(
                              label: 'Hadir: $_hadirHariIni',
                              color: const Color(0xFF16A34A),
                              bgColor: const Color(0xFFDCFCE7),
                            ),
                            _StatusPill(
                              label: 'Izin/Sakit: $_izinSakitHariIni',
                              color: const Color(0xFFB45309),
                              bgColor: const Color(0xFFFEF3C7),
                            ),
                            _StatusPill(
                              label: 'Belum Absen: $belumAbsen',
                              color: const Color(0xFFB91C1C),
                              bgColor: const Color(0xFFFEE2E2),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MenuItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 26, color: color),
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: AppTextStyle.bodyMedium.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: AppTextStyle.headingSmall.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.bodySmall.copyWith(
              fontSize: 11.5,
              color: const Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;

  const _StatusPill({
    required this.label,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyle.bodySmall.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
