import 'package:flutter/material.dart'; // Komponen dasar UI Flutter.

import '../../../models/guru_model.dart'; // Model data GuruItem untuk merepresentasikan satu guru.
import '../../../services/guru_service.dart'; // Service API untuk CRUD data guru.
import '../../../utilis/app_colors.dart'; // Palet warna standar aplikasi.
import '../../../utilis/app_text_style.dart'; // Gaya tipografi standar aplikasi.
import 'tambah_guru_page.dart'; // Halaman form untuk tambah maupun edit data guru.

/// Halaman Data Guru (Role Admin) untuk melihat, mencari, menambah, mengedit, dan menghapus guru.
class DataGuruPage extends StatefulWidget {
  const DataGuruPage({super.key});

  @override
  State<DataGuruPage> createState() => _DataGuruPageState();
}

/// Mengelola state daftar guru, kolom pencarian, status loading, dan error dari API.
class _DataGuruPageState extends State<DataGuruPage> {
  // Controller untuk input pencarian nama, mapel, atau NIP/NUPTK guru.
  final TextEditingController _searchController = TextEditingController();
  // Instance service yang berkomunikasi dengan endpoint /guru.
  final GuruService _guruService = GuruService();

  // Kata kunci pencarian aktif yang diketik admin.
  String _keyword = '';
  // Daftar seluruh guru yang berhasil dimuat dari server.
  List<GuruItem> _guruList = [];
  // Menandakan proses pengambilan data dari server sedang berlangsung.
  bool _isLoading = true;
  // Menyimpan pesan error apabila request ke server gagal.
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Muat data guru dari API pertama kali saat halaman dibuka.
    _fetchGuruList();
  }

  @override
  void dispose() {
    // Bersihkan controller pencarian saat halaman ditutup agar tidak memakan memori.
    _searchController.dispose();
    super.dispose();
  }

  /// Mengambil daftar guru dari backend melalui [GuruService.fetchAll].
  Future<void> _fetchGuruList() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _guruService.fetchAll();
      // Pastikan halaman masih aktif sebelum memperbarui state.
      if (!mounted) return;
      setState(() {
        _guruList = list;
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

  /// Menyaring daftar guru secara real-time di client berdasarkan nama, mapel, atau NIP/NUPTK.
  List<GuruItem> get _filtered => _guruList
      .where((g) =>
          g.nama.toLowerCase().contains(_keyword.toLowerCase()) ||
          g.mapel.toLowerCase().contains(_keyword.toLowerCase()) ||
          g.nipNuptk.toLowerCase().contains(_keyword.toLowerCase()))
      .toList();

  /// Membuka halaman form Tambah Guru, lalu mengirim data baru ke API jika pengguna menekan simpan.
  Future<void> _openTambah() async {
    // Kirim existingGuruList agar form bisa memvalidasi duplikasi nama, NIP, email, dan telepon.
    final guru = await Navigator.push<GuruItem>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahGuruPage(existingGuruList: _guruList),
      ),
    );

    // Jika pengguna menekan kembali tanpa menyimpan (guru == null), hentikan proses.
    if (!mounted || guru == null) return;

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menyimpan data guru...'),
          duration: Duration(seconds: 1),
        ),
      );
      // Simpan guru baru ke backend lewat POST /guru, lalu muat ulang daftar terbaru.
      await _guruService.create(guru);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data guru berhasil ditambahkan')),
      );
      _fetchGuruList();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  /// Membuka halaman form dalam mode Edit dengan membawa data [guru] yang dipilih.
  Future<void> _openEdit(GuruItem guru) async {
    final updatedGuru = await Navigator.push<GuruItem>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahGuruPage(
          guru: guru,
          existingGuruList: _guruList,
        ),
      ),
    );

    if (!mounted || updatedGuru == null) return;

    // Pastikan ID guru tersedia sebelum memanggil endpoint PUT /guru/{id}.
    final id = guru.id ?? updatedGuru.id;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID guru tidak ditemukan untuk pembaruan'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Memperbarui data guru...'),
          duration: Duration(seconds: 1),
        ),
      );
      // Kirim perubahan data guru ke server lalu refresh daftar.
      await _guruService.update(id, updatedGuru);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data guru berhasil diperbarui')),
      );
      _fetchGuruList();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  /// Menampilkan dialog konfirmasi sebelum menghapus data [guru] dari server.
  void _confirmDelete(GuruItem guru) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        title: Text(
          'Hapus Guru',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 18),
        ),
        content: Text(
          'Yakin ingin menghapus ${guru.nama}?',
          style: AppTextStyle.bodyMedium.copyWith(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(fontSize: 15)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // Jika item belum memiliki ID server, cukup hapus dari list lokal.
              if (guru.id == null) {
                setState(() => _guruList.remove(guru));
                return;
              }

              try {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Menghapus data guru...'),
                    duration: Duration(seconds: 1),
                  ),
                );
                // Hapus data guru di backend lewat DELETE /guru/{id} lalu refresh daftar.
                await _guruService.delete(guru.id!);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data guru berhasil dihapus')),
                );
                _fetchGuruList();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceFirst('Exception: ', '')),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.error, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Hitung daftar guru yang sudah difilter sesuai kata kunci pencarian.
    final data = _filtered;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: 64,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.textPrimary,
            size: 28,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Data Guru',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 20),
        ),
        // Tombol "+ Tambah" di kanan AppBar untuk membuka form tambah guru.
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: SizedBox(
                height: 40,
                child: ElevatedButton(
                  onPressed: _openTambah,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    '+ Tambah',
                    style: AppTextStyle.button.copyWith(fontSize: 15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          children: [
            // Kolom pencarian real-time berdasarkan nama, mapel, atau NIP/NUPTK.
            Container(
              height: 54,
              decoration: _cardDecoration(radius: 12),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _keyword = v),
                style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: 'Cari nama guru / mapel...',
                  hintStyle: AppTextStyle.hint.copyWith(fontSize: 16),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 26,
                    color: AppColors.textPrimary,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Area daftar guru (loading, error, kosong, atau list kartu guru).
            Expanded(
              child: _buildContent(data),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan tampilan sesuai state halaman: Loading, Error, Data Kosong, atau ListView Data Guru.
  Widget _buildContent(List<GuruItem> data) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // Tampilan saat gagal memuat data dari API, lengkap dengan tombol "Coba Lagi".
    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: AppTextStyle.bodyMedium.copyWith(
                fontSize: 15,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchGuruList,
              icon: const Icon(Icons.refresh, size: 20),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
              ),
            ),
          ],
        ),
      );
    }

    // Tampilan saat data kosong (tetap mendukung pull-to-refresh).
    if (data.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchGuruList,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: Center(
                child: Text(
                  _keyword.isEmpty
                      ? 'Belum ada data guru'
                      : 'Data guru "$_keyword" tidak ditemukan',
                  style: AppTextStyle.bodyMedium.copyWith(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Daftar kartu guru dengan fitur tarik ke bawah (RefreshIndicator) untuk muat ulang dari server.
    return RefreshIndicator(
      onRefresh: _fetchGuruList,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: data.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          final guru = data[i];
          return _GuruCard(
            guru: guru,
            onEdit: () => _openEdit(guru),
            onDelete: () => _confirmDelete(guru),
          );
        },
      ),
    );
  }
}

/// Dekorasi kartu putih dengan sudut membulat dan bayangan halus yang dipakai ulang.
BoxDecoration _cardDecoration({double radius = 14}) {
  return BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: const [
      BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
  );
}

/// Widget kartu untuk menampilkan ringkasan satu guru (nama, mapel, NIP, status aktif, & menu aksi).
class _GuruCard extends StatelessWidget {
  final GuruItem guru;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _GuruCard({
    required this.guru,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          // Avatar placeholder guru
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFFE5E7EB),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, size: 36, color: Color(0xFF374151)),
          ),
          const SizedBox(width: 14),
          // Informasi nama, mata pelajaran, dan NIP/NUPTK guru
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guru.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.headingSmall.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 3),
                Text(
                  guru.mapel.isNotEmpty ? 'Guru ${guru.mapel}' : 'Guru Pengajar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodySmall.copyWith(fontSize: 13),
                ),
                if (guru.nipNuptk.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'NIP/NUPTK: ${guru.nipNuptk}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.bodySmall.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Badge status Aktif (hijau) atau Nonaktif (merah)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: guru.aktif
                  ? AppColors.primaryLight
                  : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              guru.aktif ? 'Aktif' : 'Nonaktif',
              style: AppTextStyle.bodySmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: guru.aktif ? AppColors.primary : AppColors.error,
              ),
            ),
          ),
          // Menu titik tiga (PopupMenuButton) untuk memilih aksi Edit atau Hapus
          PopupMenuButton<String>(
            color: AppColors.white,
            padding: const EdgeInsets.all(4),
            icon: const Icon(
              Icons.more_vert,
              size: 28,
              color: AppColors.textPrimary,
            ),
            onSelected: (v) {
              if (v == 'edit') onEdit();
              if (v == 'hapus') onDelete();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                height: 48,
                child: Text(
                  'Edit',
                  style: AppTextStyle.bodyMedium.copyWith(fontSize: 15),
                ),
              ),
              PopupMenuItem(
                value: 'hapus',
                height: 48,
                child: Text(
                  'Hapus',
                  style: AppTextStyle.bodyMedium.copyWith(
                    fontSize: 15,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
