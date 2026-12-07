import 'package:flutter/material.dart';

import '../../utilis/app_colors.dart';
import '../../utilis/app_text_style.dart';

import '../../models/tugas_model.dart';
import '../../services/auth_service.dart';
import '../../services/materi_service.dart';
import '../../services/tugas_service.dart';
import '../../widgets/siswa_bottom_nav.dart';
import 'materi/materi_page.dart';
import 'tugas/tugas_page.dart';
import 'tugas/upload_tugas_page.dart';
import 'profile/profil_siswa_page.dart';

/// Halaman utama siswa: beranda, ringkasan aktivitas, dan navigasi ke Materi, Tugas, Profil.
class SiswaHomePage extends StatefulWidget {
  const SiswaHomePage({super.key});

  @override
  State<SiswaHomePage> createState() => _SiswaHomePageState();
}

class _SiswaHomePageState extends State<SiswaHomePage> {
  // Tab yang sedang aktif di bottom nav
  int _currentIndex = 0;
  // Penanda untuk memicu muat ulang halaman Materi dan Tugas
  int _tabTick = 0;
  int _jumlahMateri = 0;
  int _jumlahTugas = 0;
  List<TugasItem> _tugasTerbaru = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _muatDataSiswa();
  }

  // Ubah string deadline ke format "1 Januari 2025, 08.00 WIB" (zona waktu UTC+7)
  String _formatDeadline(String value) {
    try {
      final tanggal = DateTime.parse(
        value,
      ).toUtc().add(const Duration(hours: 7));

      const bulan = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];

      final jam = tanggal.hour.toString().padLeft(2, '0');
      final menit = tanggal.minute.toString().padLeft(2, '0');

      return '${tanggal.day} ${bulan[tanggal.month - 1]} '
          '${tanggal.year}, $jam.$menit WIB';
    } catch (_) {
      // Jika gagal di-parse, tampilkan apa adanya
      return value;
    }
  }

  // Ambil materi dan tugas, lalu hitung jumlah yang belum selesai
  Future<void> _muatDataSiswa() async {
    setState(() => _loading = true);

    try {
      final classId = AuthService.instance.currentStudentClassId;

      final materi = await MateriService.instance.ambilDaftarMateri(
        classId: classId,
      );

      final completedIds = await MateriService.instance.ambilMateriSelesai();

      final tugas = await TugasService.instance.ambilDaftarTugas(
        classId: classId,
      );

      // Ambil tugas yang belum dikumpulkan.
      final tugasBelumDikerjakan = tugas.where((t) => !t.isSubmitted).toList();

      // Urutkan dari tugas terbaru.
      tugasBelumDikerjakan.sort((a, b) {
        if (a.createdAt != null && b.createdAt != null) {
          return b.createdAt!.compareTo(a.createdAt!);
        }

        return b.id.compareTo(a.id);
      });

      if (mounted) {
        setState(() {
          // Materi yang belum ditandai selesai
          _jumlahMateri = materi
              .where((m) => !completedIds.contains(m.id))
              .length;

          _jumlahTugas = tugasBelumDikerjakan.length;

          // Tampilkan maksimal 3 tugas yang belum dikumpulkan.
          _tugasTerbaru = tugasBelumDikerjakan.take(3).toList();

          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Gagal memuat data siswa: $e');

      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // Pindah tab; data beranda dimuat ulang saat kembali ke tab pertama
  void _changePage(int index) {
    setState(() {
      _currentIndex = index;
      // Beranda tidak memakai _tabTick, jadi hanya naik untuk tab lain
      if (index != 0) _tabTick++;
    });
    if (index == 0) {
      _muatDataSiswa();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Semua halaman dibuat sekali dan dipertahankan state-nya lewat IndexedStack
    final pages = [
      _buildHomeContent(),
      MateriPage(refreshTick: _tabTick),
      TugasPage(refreshTick: _tabTick),
      const ProfilSiswaPage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(index: _currentIndex, children: pages),
      ),
      bottomNavigationBar: SiswaBottomNav(
        currentIndex: _currentIndex,
        onTap: _changePage,
      ),
    );
  }

  // Isi tab Beranda (tarik ke bawah untuk memuat ulang)
  Widget _buildHomeContent() {
    return RefreshIndicator(
      onRefresh: _muatDataSiswa,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header siswa
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE5E7EB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 32,
                    color: Color(0xFF374151),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Assalamu’alaikum,', style: AppTextStyle.bodySmall),
                      Text(
                        AuthService.instance.currentStudentName ?? 'Siswa',
                        style: AppTextStyle.headingSmall,
                      ),
                      Text('Siswa', style: AppTextStyle.bodySmall),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Banner motivasi dengan gambar masjid
            Container(
              width: double.infinity,
              height: 130,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2F9E62), Color(0xFF4ADE80)],
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 16,
                    top: 16,
                    right: 12,
                    child: Text(
                      'Jadikan Ilmu sebagai\n'
                      'jalan meraih ridha Allah',
                      style: AppTextStyle.headingSmall.copyWith(
                        color: AppColors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Image.asset(
                      'assets/image/masjid.png',
                      height: 180,
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Ringkasan aktivitas (tap untuk pindah ke tab terkait)
            Text(
              'Aktivitas Pembelajaran',
              style: AppTextStyle.headingSmall.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _ActivityCard(
                    icon: Icons.menu_book_outlined,
                    count: '$_jumlahMateri',
                    label: 'Materi Belum Dibaca',
                    onTap: () => _changePage(1),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _ActivityCard(
                    icon: Icons.assignment_turned_in_outlined,
                    count: '$_jumlahTugas',
                    label: 'Tugas Perlu Dikerjakan',
                    onTap: () => _changePage(2),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Tugas terbaru
            Text(
              'Tugas Terbaru',
              style: AppTextStyle.headingSmall.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 12),
            // Loading / kosong / daftar tugas
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_tugasTerbaru.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Belum ada tugas baru yang perlu dikerjakan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              )
            else
              ..._tugasTerbaru.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TaskCard(
                    title: t.subjectName,
                    line1: t.title,
                    line2: 'Batas: ${_formatDeadline(t.deadline)}',
                    // Buka halaman upload, lalu muat ulang data setelah kembali
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UploadTugasPage(
                          title: t.title,
                          subject: t.subjectName,
                          deadline: t.deadline,
                          publicId: t.publicId,
                        ),
                      ),
                    ).then((_) => _muatDataSiswa()),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Kartu ringkasan aktivitas (ikon, jumlah, label) yang bisa di-tap
class _ActivityCard extends StatelessWidget {
  final IconData icon;
  final String count;
  final String label;
  final VoidCallback onTap;

  const _ActivityCard({
    required this.icon,
    required this.count,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      elevation: 4,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 26, color: const Color(0xFF219653)),
              const SizedBox(height: 6),
              Text(
                count,
                style: AppTextStyle.headingSmall.copyWith(fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTextStyle.bodySmall.copyWith(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Kartu satu tugas: mapel, judul, batas waktu, dan badge "Baru"
class _TaskCard extends StatelessWidget {
  final String title;
  final String line1;
  final String line2;
  final VoidCallback onTap;

  const _TaskCard({
    required this.title,
    required this.line1,
    required this.line2,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      elevation: 4,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.description,
                  size: 30,
                  color: Color(0xFF60A5FA),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyle.headingSmall.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      line1,
                      style: AppTextStyle.bodySmall.copyWith(
                        fontSize: 10,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      line2,
                      style: AppTextStyle.bodySmall.copyWith(
                        fontSize: 10,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              // Badge "Baru" (daftar ini hanya berisi tugas yang belum dikumpulkan)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD9D9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Baru',
                  style: TextStyle(
                    color: Color(0xFFEF4444),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
