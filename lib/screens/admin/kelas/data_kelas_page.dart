import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter yang dipakai halaman.

import '../../../models/kelas_model.dart'; // Memakai model untuk menyimpan informasi sebuah kelas.
import '../../../services/master_data_service.dart'; // Memakai layanan untuk mengambil dan mengubah data kelas.
import '../../../utilis/app_colors.dart'; // Memakai warna yang konsisten dengan tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks yang konsisten dengan tema aplikasi.
import 'tambah_kelas_page.dart'; // Membuka formulir untuk menambah atau mengubah kelas.

// Widget halaman daftar data kelas yang memiliki state sendiri.
class DataKelasPage extends StatefulWidget {
  // Membuat halaman dengan key opsional dari Flutter.
  const DataKelasPage({super.key});

  // Membuat state yang menyimpan data dan kondisi halaman.
  @override
  State<DataKelasPage> createState() => _DataKelasPageState();
}

// Menyimpan state, logika pemuatan, pencarian, dan filter data kelas.
class _DataKelasPageState extends State<DataKelasPage> {
  // Daftar kelas yang diterima dari layanan data.
  List<KelasItem> _kelasList = [];
  // Menandakan bahwa data sedang dimuat.
  bool _isLoading = true;
  // Menyimpan pesan jika pengambilan data mengalami kegagalan.
  String? _errorMessage;

  // Mengelola teks yang dimasukkan pada kolom pencarian.
  final TextEditingController _searchController = TextEditingController();
  // Menyimpan kata kunci yang dipakai untuk mencari nama kelas.
  String _keyword = '';
  // Menyimpan tingkat kelas yang sedang dipilih pada filter.
  String _selectedTingkat = 'Semua';

  @override
  void initState() {
    // Menjalankan inisialisasi bawaan State.
    super.initState();
    // Ambil data kelas dari server saat halaman pertama kali dibuka.
    _fetchKelas();
  }

  @override
  void dispose() {
    // Melepaskan controller agar tidak memakai memori setelah halaman ditutup.
    _searchController.dispose();
    // Menjalankan pembersihan bawaan State.
    super.dispose();
  }

  /// Mengambil daftar seluruh kelas dari API melalui MasterDataService.
  Future<void> _fetchKelas() async {
    // Tampilkan indikator pemuatan dan hapus pesan error sebelumnya.
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      // Meminta daftar kelas terbaru dari layanan.
      final items = await MasterDataService.instance.fetchKelas();
      // Jangan memperbarui UI jika halaman sudah tidak aktif.
      if (!mounted) return;
      // Simpan hasil dan hentikan indikator pemuatan.
      setState(() {
        _kelasList = items;
        _isLoading = false;
      });
    } catch (e) {
      // Jangan memperbarui UI jika halaman sudah tidak aktif.
      if (!mounted) return;
      // Simpan pesan error yang lebih mudah dibaca dan hentikan pemuatan.
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  /// Menyaring daftar kelas berdasarkan kata kunci pencarian dan filter tingkat (7/8/9/Semua).
  List<KelasItem> get _filtered => _kelasList
      .where(
        (kelas) =>
            // Cocokkan nama tanpa membedakan huruf besar atau kecil.
            kelas.nama.toLowerCase().contains(_keyword.trim().toLowerCase()) &&
            // Tampilkan semua tingkat atau hanya tingkat yang dipilih.
            (_selectedTingkat == 'Semua' || kelas.tingkat == _selectedTingkat),
      )
      // Ubah hasil penyaringan menjadi daftar yang dapat ditampilkan.
      .toList();

  /// Membuka halaman form tambah/ubah kelas, lalu mengirim hasilnya ke API (create/update).
  Future<void> _openForm({KelasItem? kelas}) async {
    // Buka formulir; nilai kelas null berarti pengguna ingin menambah data.
    final result = await Navigator.push<KelasItem>(
      context,
      MaterialPageRoute(builder: (_) => TambahKelasPage(kelas: kelas)),
    );
    // Abaikan hasil jika halaman ditutup atau formulir tidak mengembalikan data.
    if (!mounted || result == null) return;

    try {
      // Buat data baru jika formulir dibuka tanpa kelas awal.
      if (kelas == null) {
        await MasterDataService.instance.createKelas(result);
        // Periksa bahwa halaman masih aktif sebelum menampilkan notifikasi.
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kelas berhasil ditambahkan')),
        );
        // Perbarui data yang sudah ada jika kelas memiliki ID.
      } else if (kelas.id != null) {
        await MasterDataService.instance.updateKelas(kelas.id!, result);
        // Periksa bahwa halaman masih aktif sebelum menampilkan notifikasi.
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kelas berhasil diperbarui')),
        );
      }
      // Muat ulang data agar perubahan langsung terlihat.
      _fetchKelas();
    } catch (e) {
      // Abaikan notifikasi jika halaman sudah tidak aktif.
      if (!mounted) return;
      // Tampilkan pesan kegagalan menggunakan warna error aplikasi.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  /// Menampilkan dialog konfirmasi sebelum menghapus kelas dari server.
  Future<void> _confirmDelete(KelasItem kelas) async {
    // Minta konfirmasi pengguna sebelum menghapus data.
    final hapus = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
              'Hapus Data Kelas?',
              textAlign: TextAlign.center,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Apakah Anda yakin ingin menghapus kelas "${kelas.nama}"? Tindakan ini tidak dapat dibatalkan.',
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
                    onPressed: () => Navigator.pop(dialogContext, false),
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
                    onPressed: () => Navigator.pop(dialogContext, true),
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
    // Hapus hanya jika disetujui dan kelas memiliki ID.
    if (hapus == true && mounted && kelas.id != null) {
      try {
        // Kirim permintaan penghapusan ke layanan data.
        await MasterDataService.instance.deleteKelas(kelas.id!);
        // Pastikan halaman masih aktif sebelum mengakses UI.
        if (!mounted) return;
        // Beri tahu pengguna bahwa kelas berhasil dihapus.
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Kelas berhasil dihapus')));
        // Ambil ulang daftar terbaru setelah penghapusan.
        _fetchKelas();
      } catch (e) {
        // Abaikan notifikasi jika halaman sudah tidak aktif.
        if (!mounted) return;
        // Tampilkan pesan kegagalan penghapusan kepada pengguna.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _handleAction(KelasItem kelas, String action) {
    // Jalankan tindakan sesuai pilihan pada menu kelas.
    switch (action) {
      case 'edit':
        // Buka formulir dengan data kelas yang dipilih.
        _openForm(kelas: kelas);
      case 'delete':
        // Minta konfirmasi sebelum menghapus kelas yang dipilih.
        _confirmDelete(kelas);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Siapkan data yang sudah disaring untuk ditampilkan.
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
                            'Data Kelas',
                            style: AppTextStyle.headingSmall.copyWith(
                              fontSize: 19,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${_kelasList.length} kelas terdaftar',
                            style: AppTextStyle.bodySmall.copyWith(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openForm(),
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
                  // Baris pencarian dan filter tingkat kelas.
                  Row(
                    children: [
                      Expanded(
                        child: _SearchField(
                          controller: _searchController,
                          hint: 'Cari nama kelas...',
                          onChanged: (value) =>
                              setState(() => _keyword = value),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _TingkatFilter(
                        value: _selectedTingkat,
                        onChanged: (value) =>
                            setState(() => _selectedTingkat = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
              // Tampilkan indikator saat data masih dimuat.
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  // Tampilkan pesan error dan tombol untuk mencoba lagi.
                  : _errorMessage != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: AppTextStyle.bodyMedium.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            // Ulangi pemuatan data jika tombol ditekan.
                            onPressed: _fetchKelas,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    )
                  // Beri tahu pengguna jika hasil pencarian tidak ditemukan.
                  : data.isEmpty
                  ? Center(
                      child: Text(
                        'Data kelas tidak ditemukan',
                        style: AppTextStyle.bodyMedium.copyWith(
                          fontSize: 16,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      // Muat ulang data saat daftar ditarik ke bawah.
                      onRefresh: _fetchKelas,
                      // Tampilkan daftar kelas dengan jarak antar kartu.
                      child: ListView.separated(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: data.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          // Ambil kelas pada posisi daftar yang sedang dibuat.
                          final kelas = data[index];
                          // Tampilkan kartu kelas dan teruskan pilihan tindakannya.
                          return _KelasCard(
                            kelas: kelas,
                            onAction: (action) => _handleAction(kelas, action),
                          );
                        },
                      ),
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
}

// Kartu ringkas yang menampilkan informasi dan menu tindakan sebuah kelas.
class _KelasCard extends StatelessWidget {
  // Data kelas yang ditampilkan pada kartu.
  final KelasItem kelas;
  // Callback untuk meneruskan pilihan menu kepada halaman induk.
  final ValueChanged<String> onAction;

  // Membuat kartu dengan data dan callback yang wajib diberikan.
  const _KelasCard({required this.kelas, required this.onAction});

  @override
  Widget build(BuildContext context) {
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF0D9488).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.meeting_room_outlined,
              color: Color(0xFF0D9488),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        kelas.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.headingSmall.copyWith(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCCFBF1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Tingkat ${kelas.tingkat}',
                        style: AppTextStyle.bodySmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0D9488),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Wali: ${kelas.waliKelas ?? 'Belum ditentukan'} · ${kelas.tahunAjaran}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodySmall.copyWith(
                    fontSize: 12,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            color: AppColors.white,
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 22,
              color: Color(0xFF6B7280),
            ),
            onSelected: onAction,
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
                value: 'delete',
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

// Kolom pencarian nama kelas yang dapat digunakan ulang.
class _SearchField extends StatelessWidget {
  // Controller untuk membaca dan mengelola teks kolom.
  final TextEditingController controller;
  // Petunjuk yang ditampilkan saat kolom masih kosong.
  final String hint;
  // Callback yang menerima teks setiap kali pengguna mengetik.
  final ValueChanged<String> onChanged;

  // Membuat kolom pencarian dengan controller, petunjuk, dan callback.
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  // Membuat tampilan kolom input pencarian.
  Widget build(BuildContext context) => Container(
    // Tetapkan tinggi kolom pencarian.
    height: 54,
    // Atur latar, bayangan, dan sudut kolom.
    decoration: _cardDecoration(radius: 12),
    // Kolom untuk menerima kata kunci dari pengguna.
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
      textAlignVertical: TextAlignVertical.center,
      decoration: InputDecoration(
        // Teks petunjuk saat belum ada kata kunci.
        hintText: hint,
        hintStyle: AppTextStyle.hint.copyWith(fontSize: 16),
        // Ikon pencarian di sebelah kiri kolom.
        prefixIcon: const Icon(
          Icons.search,
          size: 26,
          color: AppColors.textPrimary,
        ),
        // Hilangkan garis batas bawaan input.
        border: InputBorder.none,
        // Atur jarak teks dari sisi atas dan bawah.
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
  );
}

// Ikon lingkaran yang menandai informasi dokumen kelas.
class _DocumentIcon extends StatelessWidget {
  // Konstruktor ikon tanpa parameter.
  const _DocumentIcon();

  @override
  // Membuat lingkaran dan ikon dokumen di dalamnya.
  Widget build(BuildContext context) => Container(
    // Atur lebar dan tinggi lingkaran ikon.
    width: 48,
    height: 48,
    // Beri warna latar dan bentuk lingkaran.
    decoration: const BoxDecoration(
      color: Color(0xFFE5E7EB),
      shape: BoxShape.circle,
    ),
    // Tampilkan ikon dokumen dengan ukuran dan warna yang ditentukan.
    child: const Icon(Icons.description, size: 28, color: Color(0xFF777777)),
  );
}

// Dropdown untuk menyaring daftar berdasarkan tingkat kelas.
class _TingkatFilter extends StatelessWidget {
  // Nilai tingkat yang sedang dipilih.
  final String value;
  // Callback untuk memberi tahu halaman saat pilihan berubah.
  final ValueChanged<String> onChanged;

  // Membuat filter dengan nilai awal dan callback perubahan.
  const _TingkatFilter({required this.value, required this.onChanged});

  @override
  // Membuat dropdown pilihan tingkat kelas.
  Widget build(BuildContext context) => Container(
    // Atur tinggi filter.
    height: 54,
    // Beri jarak isi dropdown dari sisi kiri dan kanan.
    padding: const EdgeInsets.symmetric(horizontal: 12),
    // Gunakan dekorasi kartu dengan sudut membulat.
    decoration: _cardDecoration(radius: 12),
    // Sembunyikan garis bawah bawaan dropdown.
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        // Beri identitas tetap agar widget filter dapat dikenali Flutter.
        key: const ValueKey('filter-tingkat'),
        // Tampilkan pilihan yang sedang aktif.
        value: value,
        dropdownColor: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        // Buat opsi semua tingkat serta tingkat 7, 8, dan 9.
        items: const ['Semua', '7', '8', '9']
            .map(
              // Ubah setiap nilai menjadi item dropdown.
              (tingkat) => DropdownMenuItem(
                key: ValueKey('filter-tingkat-$tingkat'),
                value: tingkat,
                // Tampilkan label sesuai nilai tingkat.
                child: Text(tingkat == 'Semua' ? 'Semua' : 'Tingkat $tingkat'),
              ),
            )
            .toList(),
        onChanged: (tingkat) {
          // Teruskan pilihan hanya jika nilainya tidak null.
          if (tingkat != null) onChanged(tingkat);
        },
      ),
    ),
  );
}

// Membuat dekorasi kartu putih dengan sudut membulat dan bayangan ringan.
BoxDecoration _cardDecoration({double radius = 14}) => BoxDecoration(
  // Gunakan warna putih dari palet aplikasi.
  color: AppColors.white,
  // Bulatkan sudut sesuai nilai radius yang diberikan.
  borderRadius: BorderRadius.circular(radius),
  // Tambahkan bayangan halus di bawah kartu.
  boxShadow: const [
    BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 2)),
  ],
);
