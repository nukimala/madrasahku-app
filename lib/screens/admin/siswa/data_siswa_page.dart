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
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Hapus Siswa',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 18),
        ),
        content: Text(
          'Yakin ingin menghapus ${siswa.nama}?',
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
                  const SnackBar(content: Text('Data siswa berhasil dihapus')),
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
    // Dapatkan daftar siswa sesuai filter pencarian saat ini.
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
          'Data Siswa',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 20),
        ),
        // Tombol "+ Tambah" di kanan AppBar untuk membuka halaman tambah siswa.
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
            // Kolom pencarian siswa (nama, kelas, atau NIS).
            Container(
              height: 54,
              decoration: _cardDecoration(radius: 12),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _keyword = v),
                style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: 'Cari nama siswa / kelas...',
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

            // Daftar konten utama yang menyesuaikan state loading, error, kosong, atau terisi.
            Expanded(
              child: _buildContent(data),
            ),
          ],
        ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          // Avatar placeholder siswa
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
          // Informasi nama, kelas, dan NIS siswa
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  siswa.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.headingSmall.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 3),
                // Cegah penulisan ganda seperti "Kelas Kelas 7A".
                Text(
                  siswa.kelas.isNotEmpty
                      ? (siswa.kelas.toLowerCase().startsWith('kelas') ? siswa.kelas : 'Kelas ${siswa.kelas}')
                      : 'Belum ada kelas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodySmall.copyWith(fontSize: 13),
                ),
                if (siswa.nis.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'NIS: ${siswa.nis}',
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
          // Badge status Aktif / Nonaktif
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: siswa.aktif
                  ? AppColors.primaryLight
                  : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              siswa.aktif ? 'Aktif' : 'Nonaktif',
              style: AppTextStyle.bodySmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: siswa.aktif ? AppColors.primary : AppColors.error,
              ),
            ),
          ),
          // Menu titik tiga (PopupMenuButton) untuk memilih Edit atau Hapus siswa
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
