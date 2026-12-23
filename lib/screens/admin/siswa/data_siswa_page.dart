import 'package:flutter/material.dart'; // Komponen dasar UI Flutter.

import '../../../models/siswa_model.dart'; // Model data SiswaItem untuk setiap record siswa.
import '../../../services/siswa_service.dart'; // Service API untuk operasi CRUD siswa.
import '../../../utilis/app_colors.dart'; // Palet warna standar aplikasi.
import '../../../utilis/app_text_style.dart'; // Gaya teks standar aplikasi.
import 'tambah_siswa_page.dart'; // Halaman form tambah dan edit data siswa.

/// Halaman Data Siswa (Role Admin) untuk menampilkan, mencari, menambah, mengubah, dan menghapus siswa.
class DataSiswaPage extends StatefulWidget {
  const DataSiswaPage({super.key});

  @override
  State<DataSiswaPage> createState() => _DataSiswaPageState();
}

/// Mengelola state daftar siswa, kata kunci pencarian, status loading, dan error API.
class _DataSiswaPageState extends State<DataSiswaPage> {
  // Controller kolom input pencarian siswa.
  final TextEditingController _searchController = TextEditingController();
  // Service untuk mengambil dan memodifikasi data siswa di server.
  final SiswaService _siswaService = SiswaService();

  // Kata kunci pencarian aktif.
  String _keyword = '';
  // Daftar seluruh siswa yang berhasil diambil dari server.
  List<SiswaItem> _siswaList = [];
  // Penanda apakah data masih dimuat dari backend.
  bool _isLoading = true;
  // Pesan error jika pengambilan data gagal.
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Ambil daftar siswa dari API saat halaman pertama kali dibuat.
    _fetchSiswaList();
  }

  @override
  void dispose() {
    // Bebaskan controller saat halaman ditutup agar tidak terjadi memory leak.
    _searchController.dispose();
    super.dispose();
  }

  /// Mengambil daftar seluruh siswa dari endpoint GET /siswa.
  Future<void> _fetchSiswaList() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _siswaService.fetchAll();
      if (!mounted) return;
      setState(() {
        _siswaList = list;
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

  /// Menyaring daftar siswa berdasarkan nama, kelas, atau NIS secara case-insensitive.
  List<SiswaItem> get _filtered => _siswaList
      .where((s) =>
          s.nama.toLowerCase().contains(_keyword.toLowerCase()) ||
          s.kelas.toLowerCase().contains(_keyword.toLowerCase()) ||
          s.nis.toLowerCase().contains(_keyword.toLowerCase()))
      .toList();

  /// Membuka form Tambah Siswa, lalu mengirim data hasil input ke API POST /siswa.
  Future<void> _openTambah() async {
    final siswa = await Navigator.push<SiswaItem>(
      context,
      MaterialPageRoute(builder: (_) => const TambahSiswaPage()),
    );

    if (!mounted || siswa == null) return;

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menyimpan data siswa...'),
          duration: Duration(seconds: 1),
        ),
      );
      await _siswaService.create(siswa);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data siswa berhasil ditambahkan')),
      );
      // Muat ulang data siswa dari server setelah berhasil ditambah.
      _fetchSiswaList();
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

  /// Membuka form dalam mode Edit untuk mengubah data [siswa], lalu mengirim pembaruan ke API PUT /siswa/{id}.
  Future<void> _openEdit(SiswaItem siswa) async {
    final updatedSiswa = await Navigator.push<SiswaItem>(
      context,
      MaterialPageRoute(builder: (_) => TambahSiswaPage(siswa: siswa)),
    );

    if (!mounted || updatedSiswa == null) return;

    // Pastikan ID siswa tersedia sebelum memanggil endpoint update.
    final id = siswa.id ?? updatedSiswa.id;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID siswa tidak ditemukan untuk pembaruan'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Memperbarui data siswa...'),
          duration: Duration(seconds: 1),
        ),
      );
      await _siswaService.update(id, updatedSiswa);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data siswa berhasil diperbarui')),
      );
      _fetchSiswaList();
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

  /// Menampilkan dialog konfirmasi penghapusan siswa sebelum memanggil endpoint DELETE /siswa/{id}.
  void _confirmDelete(SiswaItem siswa) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.error,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Hapus Data Siswa?',
              textAlign: TextAlign.center,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Apakah Anda yakin ingin menghapus data "${siswa.nama}"? Tindakan ini tidak dapat dibatalkan.',
              textAlign: TextAlign.center,
              style: AppTextStyle.bodyMedium.copyWith(
                fontSize: 13.5,
                color: const Color(0xFF6B7280),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF374151),
                      side: const BorderSide(color: Color(0xFFD1D5DB)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      // Jika tidak ada ID server, hapus dari list lokal saja.
                      if (siswa.id == null) {
                        setState(() => _siswaList.remove(siswa));
                        return;
                      }

                      try {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Menghapus data siswa...'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                        await _siswaService.delete(siswa.id!);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Data siswa berhasil dihapus'),
                          ),
                        );
                        _fetchSiswaList();
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              e.toString().replaceFirst('Exception: ', ''),
                            ),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Hapus',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Dapatkan daftar siswa sesuai filter pencarian saat ini.
    final data = _filtered;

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Data Siswa',
                            style: AppTextStyle.headingSmall.copyWith(
                              fontSize: 19,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${_siswaList.length} siswa terdaftar',
                            style: AppTextStyle.bodySmall.copyWith(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _openTambah,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Tambah'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                children: [
                  // Kolom pencarian siswa (nama, kelas, atau NIS).
                  Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x08000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _keyword = v),
                      style: AppTextStyle.bodyLarge.copyWith(fontSize: 14.5),
                      textAlignVertical: TextAlignVertical.center,
                      decoration: InputDecoration(
                        hintText: 'Cari nama siswa, kelas, atau NIS...',
                        hintStyle: AppTextStyle.hint.copyWith(fontSize: 14),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 22,
                          color: Color(0xFF6B7280),
                        ),
                        suffixIcon: _keyword.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: Color(0xFF9CA3AF),
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _keyword = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Daftar konten utama yang menyesuaikan state loading, error, kosong, atau terisi.
                  Expanded(
                    child: _buildContent(data),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Membangun tampilan konten berdasarkan state: loading, error, kosong, atau daftar kartu siswa.
  Widget _buildContent(List<SiswaItem> data) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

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
              onPressed: _fetchSiswaList,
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

    // State kosong tetap dibungkus RefreshIndicator & ListView agar admin bisa tarik layar untuk refresh.
    if (data.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchSiswaList,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: Center(
                child: Text(
                  _keyword.isEmpty
                      ? 'Belum ada data siswa'
                      : 'Data siswa "$_keyword" tidak ditemukan',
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

    // List kartu siswa dengan pull-to-refresh.
    return RefreshIndicator(
      onRefresh: _fetchSiswaList,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: data.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          final siswa = data[i];
          return _SiswaCard(
            siswa: siswa,
            onEdit: () => _openEdit(siswa),
            onDelete: () => _confirmDelete(siswa),
          );
        },
      ),
    );
  }
}

/// Dekorasi kartu putih dengan bayangan lembut yang dipakai pada search bar dan kartu siswa.
BoxDecoration _cardDecoration({double radius = 14}) {
  return BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: const [
      BoxShadow(
        color: Color(0x1F000000),
        blurRadius: 8,
        offset: Offset(0, 2),
      ),
    ],
  );
}

/// Widget kartu untuk menampilkan ringkasan satu siswa (nama, kelas, NIS, status aktif, & menu aksi).
class _SiswaCard extends StatelessWidget {
  final SiswaItem siswa;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SiswaCard({
    required this.siswa,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final initial = siswa.nama.trim().isNotEmpty
        ? siswa.nama.trim()[0].toUpperCase()
        : 'S';
    final kelasText = siswa.kelas.isNotEmpty
        ? (siswa.kelas.toLowerCase().startsWith('kelas')
            ? siswa.kelas
            : 'Kelas ${siswa.kelas}')
        : 'Belum ada kelas';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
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
      child: Row(
        children: [
          // Avatar inisial siswa
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF2563EB),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Informasi nama, kelas, dan NIS siswa
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  siswa.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.headingSmall.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.meeting_room_outlined,
                      size: 13,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        kelasText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.bodySmall.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF4B5563),
                        ),
                      ),
                    ),
                  ],
                ),
                if (siswa.nis.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'NIS: ${siswa.nis}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.bodySmall.copyWith(
                      fontSize: 11.5,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Badge status Aktif / Nonaktif
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: siswa.aktif
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: siswa.aktif
                        ? const Color(0xFF16A34A)
                        : AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  siswa.aktif ? 'Aktif' : 'Nonaktif',
                  style: AppTextStyle.bodySmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: siswa.aktif
                        ? const Color(0xFF16A34A)
                        : AppColors.error,
                  ),
                ),
              ],
            ),
          ),
          // Menu titik tiga (PopupMenuButton) untuk memilih Edit atau Hapus siswa
          PopupMenuButton<String>(
            color: AppColors.white,
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 22,
              color: Color(0xFF6B7280),
            ),
            onSelected: (v) {
              if (v == 'edit') onEdit();
              if (v == 'hapus') onDelete();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                height: 44,
                child: Row(
                  children: [
                    const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: Color(0xFF374151),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Edit',
                      style: AppTextStyle.bodyMedium.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'hapus',
                height: 44,
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Hapus',
                      style: AppTextStyle.bodyMedium.copyWith(
                        fontSize: 14,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
