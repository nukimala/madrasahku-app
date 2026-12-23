import 'package:flutter/material.dart';

import '../../../services/auth_service.dart';
import '../../../services/jadwal_service.dart';
import '../../../services/master_data_service.dart';
import '../../../services/materi_service.dart';
import '../../../services/tugas_service.dart';
import '../../../utilis/app_colors.dart';
import '../../../utilis/app_text_style.dart';
import 'detail_materi_page.dart';
import '../tugas/upload_tugas_page.dart';

/// Halaman daftar materi dan tugas, dikelompokkan per mata pelajaran dan topik.
class MateriPage extends StatefulWidget {
  final VoidCallback? onBack;
  // Berubah nilainya dari luar untuk memicu muat ulang data
  final int refreshTick;
  final String? initialSubject;

  const MateriPage({
    super.key,
    this.onBack,
    this.refreshTick = 0,
    this.initialSubject,
  });

  @override
  State<MateriPage> createState() => _MateriPageState();
}

class _MateriPageState extends State<MateriPage> {
  String _kelas = 'Kelas VII';

  List<String> _mapelList = [];

  // Data topik per mata pelajaran
  final Map<String, List<_Topik>> _data = {};

  String _selectedMapel = '';
  String _query = '';
  // Menyimpan judul topik yang terbuka (bukan indeks), agar tetap benar saat daftar difilter
  final Set<String> _expanded = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muatDataDanMateri();
  }

  // Muat ulang data saat refreshTick berubah
  @override
  void didUpdateWidget(covariant MateriPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick && !_loading) {
      _muatDataDanMateri();
    }
  }

  // Format nama topik: "Minggu X - Nama", atau default jika kosong
  String _namaTopik(String? nama, Object? minggu) {
    if (nama == null || nama.isEmpty) return 'Minggu 1 - Umum';
    return minggu != null ? 'Minggu $minggu - $nama' : nama;
  }

  // Ambil mapel, materi, dan tugas dari server, lalu susun per mapel > topik
  Future<void> _muatDataDanMateri() async {
    setState(() => _loading = true);
    try {
      final auth = AuthService.instance;
      if (auth.currentRole == 'siswa') {
        _kelas = auth.currentStudentClassName ?? 'Kelas Siswa';
      }

      // Kumpulkan daftar mapel dari jadwal
      final Set<String> mapelSet = {};
      try {
        final jadwal = await JadwalService.instance.ambilJadwalApi();
        for (final j in jadwal) {
          if (j.mataPelajaran.trim().isNotEmpty) {
            mapelSet.add(j.mataPelajaran.trim());
          }
        }
      } catch (_) {}

      // Jika jadwal kosong, ambil dari master data mapel
      if (mapelSet.isEmpty) {
        try {
          final masterMapel = await MasterDataService.instance.fetchMapel();
          for (final m in masterMapel) {
            if (m.nama.trim().isNotEmpty) {
              mapelSet.add(m.nama.trim());
            }
          }
        } catch (_) {}
      }

      final classId = auth.currentStudentClassId;
      final items = await MateriService.instance.ambilDaftarMateri(
        classId: classId,
      );
      final tugasItems = await TugasService.instance.ambilDaftarTugas(
        classId: classId,
      );
      final completedIds = await MateriService.instance.ambilMateriSelesai();

      final Map<String, List<_Topik>> tempData = {};

      // Cari topik dengan nama yang sama, atau buat baru jika belum ada
      _Topik findOrCreateTopik(String mapel, String topicName) {
        final topiks = tempData.putIfAbsent(mapel, () => []);
        return topiks.firstWhere(
          (t) => t.title == topicName,
          orElse: () {
            final t = _Topik(topicName, []);
            topiks.add(t);
            return t;
          },
        );
      }

      // Masukkan materi ke topiknya
      for (final item in items) {
        final mapel = item.subjectName.isNotEmpty ? item.subjectName : 'Umum';
        mapelSet.add(mapel);

        final topicName = _namaTopik(item.topicNama, item.topicMinggu);

        final t = findOrCreateTopik(mapel, topicName);
        final isDone = completedIds.contains(item.id);
        t.items.add(
          _Item(
            item.title,
            item.description ?? 'Silakan pelajari materi berikut',
            isDone ? _Status.selesai : _Status.lanjutkan,
            id: item.id,
            fileUrl: item.fileUrl,
          ),
        );
      }

      // Masukkan tugas ke topiknya, lengkap dengan label deadline dan status terlambat
      final now = DateTime.now();
      for (final tg in tugasItems) {
        final mapel = tg.subjectName.isNotEmpty ? tg.subjectName : 'Umum';
        mapelSet.add(mapel);

        final topicName = _namaTopik(tg.topicNama, tg.topicMinggu);

        final t = findOrCreateTopik(mapel, topicName);
        final parsedDl = DateTime.tryParse(tg.deadline);
        final isLate =
            !tg.isSubmitted && parsedDl != null && parsedDl.isBefore(now);
        final dlLabel = parsedDl != null
            ? '${parsedDl.day}/${parsedDl.month}/${parsedDl.year} ${parsedDl.hour.toString().padLeft(2, '0')}.${parsedDl.minute.toString().padLeft(2, '0')}'
            : tg.deadline;

        t.items.add(
          _Item(
            tg.title,
            dlLabel.isNotEmpty
                ? 'Deadline: $dlLabel'
                : (tg.instructions ?? 'Tugas'),
            tg.isSubmitted ? _Status.selesai : _Status.sisa,
            id: tg.id,
            publicId: tg.publicId,
            isTugas: true,
            badge: tg.isSubmitted ? null : (isLate ? 'Terlambat' : 'Tugas'),
          ),
        );
      }

      // Simpan hasil ke state dan pilih mapel pertama jika belum ada yang dipilih
      if (mounted) {
        final sortedMapel = mapelSet.toList()..sort();
        setState(() {
          _data.clear();
          _data.addAll(tempData);
          _mapelList = sortedMapel;
          if (_mapelList.isNotEmpty && !_mapelList.contains(_selectedMapel)) {
            _selectedMapel = _mapelList.first;
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Topik untuk mapel terpilih, difilter berdasarkan kata pencarian
  List<_Topik> get _topikList {
    final all = _data[_selectedMapel] ?? const <_Topik>[];
    final q = _query.trim().toLowerCase();

    if (q.isEmpty) return all;

    return all
        .where(
          (topik) =>
              topik.title.toLowerCase().contains(q) ||
              topik.items.any((item) => item.title.toLowerCase().contains(q)),
        )
        .toList();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  // Buka detail materi; jika ditandai selesai, simpan ke server dan perbarui status
  Future<void> _openDetail(_Item item) async {
    final selesai = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DetailMateriPage(
          judul: item.title,
          mapel: _selectedMapel,
          kelas: _kelas,
          deskripsi: item.subtitle,
          fileUrl: item.fileUrl,
        ),
      ),
    );

    if (selesai == true && mounted) {
      if (item.id != null) {
        await MateriService.instance.tandaiMateriSelesai(item.id!);
      }
      if (mounted) {
        setState(() => item.status = _Status.selesai);
      }
    }
  }

  // Buka halaman upload tugas, lalu muat ulang data setelah kembali
  void _openUploadTugas(_Item item) {
    final deadline = item.subtitle.startsWith('Deadline: ')
        ? item.subtitle.replaceFirst('Deadline: ', '')
        : 'Belum ditentukan';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UploadTugasPage(
          title: item.title,
          subject: _selectedMapel,
          deadline: deadline,
          publicId: item.publicId,
        ),
      ),
    ).then((_) => _muatDataDanMateri());
  }

  @override
  Widget build(BuildContext context) {
    final topikList = _topikList;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Materi Pembelajaran',
                      style: AppTextStyle.headingSmall.copyWith(
                        fontSize: 19,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pelajari materi sesuai mata pelajaran',
                      style: AppTextStyle.bodySmall.copyWith(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.85),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

            // Pencarian dan filter mata pelajaran.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  // Kolom pencarian
                  Expanded(
                    flex: 6,
                    child: Container(
                      height: 38,
                      decoration: _boxDecoration(),
                      child: TextField(
                        onChanged: (value) => setState(() => _query = value),
                        style: AppTextStyle.bodySmall.copyWith(fontSize: 12),
                        decoration: InputDecoration(
                          hintText: 'Cari Materi....',
                          hintStyle: AppTextStyle.bodySmall.copyWith(
                            fontSize: 12,
                            color: const Color(0xFF9CA3AF),
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            size: 22,
                            color: AppColors.textPrimary,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 9,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Dropdown pilih mapel
                  Expanded(
                    flex: 4,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: _boxDecoration(),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _mapelList.contains(_selectedMapel)
                              ? _selectedMapel
                              : null,
                          hint: const Text('Pilih Mapel'),
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.textPrimary,
                          ),
                          dropdownColor: AppColors.white,
                          borderRadius: BorderRadius.circular(8),
                          style: AppTextStyle.bodySmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          items: _mapelList
                              .map(
                                (mapel) => DropdownMenuItem(
                                  value: mapel,
                                  child: Text(
                                    mapel,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          // Ganti mapel dan tutup semua topik yang terbuka
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _selectedMapel = value;
                              _expanded.clear();
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Daftar topik (accordion).
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  // Tampilan kosong (belum ada materi / hasil pencarian tidak ada)
                  : topikList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.menu_book_outlined,
                            size: 48,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _query.isEmpty
                                ? 'Belum ada materi pembelajaran untuk $_selectedMapel'
                                : 'Materi "$_query" tidak ditemukan',
                            textAlign: TextAlign.center,
                            style: AppTextStyle.bodySmall,
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: topikList.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final topik = topikList[index];
                        final open = _expanded.contains(topik.title);

                        return _TopikCard(
                          topik: topik,
                          expanded: open,
                          // Buka / tutup topik
                          onToggle: () => setState(() {
                            if (open) {
                              _expanded.remove(topik.title);
                            } else {
                              _expanded.add(topik.title);
                            }
                          }),
                          onItemTap: _openDetail,
                          onKumpulkan: _openUploadTugas,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
        ],
      ),
    );
  }

  // Dekorasi kotak putih dengan bayangan (untuk kolom cari dan dropdown)
  static BoxDecoration _boxDecoration() => BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(8),
    boxShadow: const [
      BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2)),
    ],
  );
}

// Status item: selesai, lanjutkan (materi), sisa (tugas belum dikumpulkan)
enum _Status { selesai, lanjutkan, sisa }

// Satu topik berisi daftar materi dan tugas
class _Topik {
  final String title;
  final List<_Item> items;

  _Topik(this.title, this.items);
}

// Satu item di dalam topik, bisa berupa materi atau tugas
class _Item {
  final int? id;
  final String? publicId;
  final String title;
  final String subtitle;
  final bool isTugas;
  final String? badge;
  final String? fileUrl;
  _Status status;

  _Item(
    this.title,
    this.subtitle,
    this.status, {
    this.id,
    this.publicId,
    this.isTugas = false,
    this.badge,
    this.fileUrl,
  });
}

// Kartu topik yang bisa dibuka/ditutup untuk menampilkan daftar item
class _TopikCard extends StatelessWidget {
  final _Topik topik;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<_Item> onItemTap;
  final ValueChanged<_Item> onKumpulkan;

  const _TopikCard({
    required this.topik,
    required this.expanded,
    required this.onToggle,
    required this.onItemTap,
    required this.onKumpulkan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1EDED),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Judul topik (tap untuk buka/tutup)
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Topik',
                          style: AppTextStyle.bodySmall.copyWith(
                            fontSize: 10,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        Text(
                          topik.title,
                          style: AppTextStyle.headingSmall.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
          ),
          // Daftar item, tampil hanya saat topik terbuka
          if (expanded && topik.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < topik.items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 6),
                      _ItemTile(
                        item: topik.items[i],
                        onTap: () => onItemTap(topik.items[i]),
                        onKumpulkan: () => onKumpulkan(topik.items[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Baris satu item: ikon, judul, subjudul, dan chip status
class _ItemTile extends StatelessWidget {
  final _Item item;
  final VoidCallback onTap;
  final VoidCallback onKumpulkan;

  const _ItemTile({
    required this.item,
    required this.onTap,
    required this.onKumpulkan,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      // Tugas membuka halaman upload, materi membuka detail
      onTap: item.isTugas ? onKumpulkan : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            // Ikon (biru untuk tugas, hijau untuk materi)
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: item.isTugas
                    ? const Color(0xFFE0ECFF)
                    : const Color(0xFFDFF5E7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                item.isTugas
                    ? Icons.assignment_outlined
                    : Icons.menu_book_rounded,
                size: 20,
                color: item.isTugas
                    ? const Color(0xFF2563EB)
                    : const Color(0xFF219653),
              ),
            ),
            const SizedBox(width: 10),
            // Judul dan subjudul (deskripsi / deadline)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppTextStyle.headingSmall.copyWith(fontSize: 12),
                  ),
                  if (item.subtitle.isNotEmpty)
                    Text(
                      item.subtitle,
                      style: AppTextStyle.bodySmall.copyWith(
                        fontSize: 8,
                        color: AppColors.textPrimary,
                      ),
                    ),
                ],
              ),
            ),
            _statusWidget(),
          ],
        ),
      ),
    );
  }

  // Chip status sesuai kondisi item
  Widget _statusWidget() {
    switch (item.status) {
      case _Status.selesai:
        return const _Chip(
          'Selesai',
          bg: Color(0xFFD1F2DC),
          fg: Color(0xFF219653),
        );
      case _Status.lanjutkan:
        return const _Chip(
          'Lanjutkan',
          bg: Color(0xFF219653),
          fg: Colors.white,
        );
      case _Status.sisa:
        // Tugas belum dikumpulkan: badge (Tugas/Terlambat) + label kumpulkan
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _Chip(
              item.badge!,
              bg: const Color(0xFFFAD4D4),
              fg: const Color(0xFFD32F2F),
            ),
            const SizedBox(height: 4),
            const _Chip(
              'Kumpulkan Tugas',
              bg: Color(0xFF219653),
              fg: Colors.white,
            ),
          ],
        );
    }
  }
}

// Label kecil berwarna untuk menampilkan status
class _Chip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _Chip(this.label, {required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
