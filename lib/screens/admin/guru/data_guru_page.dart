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
              'Hapus Data Guru?',
              textAlign: TextAlign.center,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Apakah Anda yakin ingin menghapus data "${guru.nama}"? Tindakan ini tidak dapat dibatalkan.',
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
                          const SnackBar(
                            content: Text('Data guru berhasil dihapus'),
                          ),
                        );
                        _fetchGuruList();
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
    // Hitung daftar guru yang sudah difilter sesuai kata kunci pencarian.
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
                            'Data Guru',
                            style: AppTextStyle.headingSmall.copyWith(
                              fontSize: 19,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${_guruList.length} guru terdaftar',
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
                  // Kolom pencarian real-time berdasarkan nama, mapel, atau NIP/NUPTK.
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
                        hintText: 'Cari nama guru, mapel, atau NIP...',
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

                  // Area daftar guru (loading, error, kosong, atau list kartu guru).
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
    final initial = guru.nama.trim().isNotEmpty
        ? guru.nama.trim()[0].toUpperCase()
        : 'G';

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
          // Avatar inisial guru
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF157A4F).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF157A4F),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Informasi nama, mata pelajaran, dan NIP/NUPTK guru
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guru.nama,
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
                      Icons.menu_book_rounded,
                      size: 13,
                      color: Color(0xFF157A4F),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        guru.mapel.isNotEmpty
                            ? guru.mapel
                            : 'Guru Pengajar',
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
                if (guru.nipNuptk.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'NIP/NUPTK: ${guru.nipNuptk}',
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
          // Badge status Aktif (hijau) atau Nonaktif (merah)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: guru.aktif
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
                    color: guru.aktif
                        ? const Color(0xFF16A34A)
                        : AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  guru.aktif ? 'Aktif' : 'Nonaktif',
                  style: AppTextStyle.bodySmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: guru.aktif
                        ? const Color(0xFF16A34A)
                        : AppColors.error,
                  ),
                ),
              ],
            ),
          ),
          // Menu titik tiga (PopupMenuButton) untuk memilih aksi Edit atau Hapus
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
