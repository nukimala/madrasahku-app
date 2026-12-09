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
        // Beri judul dialog konfirmasi.
        title: Text('Hapus Kelas', style: AppTextStyle.headingSmall),
        // Tampilkan nama kelas yang akan dihapus.
        content: Text(
          'Yakin ingin menghapus kelas ${kelas.nama}?',
          style: AppTextStyle.bodyMedium,
        ),
        actions: [
          // Tutup dialog dan batalkan penghapusan.
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          // Tutup dialog dan setujui penghapusan.
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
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

    // Kerangka utama halaman dengan warna latar tema aplikasi.
    return Scaffold(
      backgroundColor: AppColors.background,
      // Bilah atas berisi navigasi kembali, judul, dan tombol tambah.
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: 64,
        leading: IconButton(
          // Ikon untuk kembali ke halaman sebelumnya.
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.textPrimary,
            size: 28,
          ),
          // Tutup halaman saat tombol kembali ditekan.
          onPressed: () => Navigator.pop(context),
        ),
        // Tampilkan judul halaman.
        title: Text(
          'Data Kelas',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 20),
        ),
        actions: [
          // Beri jarak dari sisi kanan bilah atas.
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: SizedBox(
                height: 40,
                child: ElevatedButton(
                  // Buka formulir kosong untuk menambahkan kelas baru.
                  onPressed: () => _openForm(),
                  // Atur warna, ukuran, dan bentuk tombol tambah.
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
                  // Tampilkan label tombol tambah.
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
      // Atur jarak isi halaman dari tepi layar.
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          children: [
            // Baris pencarian dan filter tingkat kelas.
            Row(
              children: [
                Expanded(
                  child: _SearchField(
                    // Sambungkan controller dan perubahan teks pencarian.
                    controller: _searchController,
                    hint: 'Cari nama kelas...',
                    onChanged: (value) => setState(() => _keyword = value),
                  ),
                ),
                const SizedBox(width: 12),
                // Filter daftar berdasarkan tingkat kelas.
                _TingkatFilter(
                  value: _selectedTingkat,
                  onChanged: (value) =>
                      setState(() => _selectedTingkat = value),
                ),
              ],
            ),
            // Beri jarak antara kontrol pencarian dan daftar kelas.
            const SizedBox(height: 24),
            // Gunakan sisa tinggi halaman untuk status atau daftar.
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
    // Bungkus isi kartu dengan latar, bayangan, dan sudut membulat.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          // Ikon dokumen sebagai penanda informasi kelas.
          const _DocumentIcon(),
          const SizedBox(width: 14),
          // Tampilkan nama, tingkat, wali kelas, dan tahun ajaran.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Nama utama kelas.
                  kelas.nama,
                  style: AppTextStyle.headingSmall.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 3),
                Text(
                  // Tingkat kelas yang sedang ditampilkan.
                  'Tingkat ${kelas.tingkat}',
                  style: AppTextStyle.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  // Wali kelas dan tahun ajaran, dengan teks panjang dipotong.
                  'Wali: ${kelas.waliKelas ?? 'Belum ditentukan'} · ${kelas.tahunAjaran}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Sediakan menu untuk mengedit atau menghapus kelas.
          PopupMenuButton<String>(
            color: AppColors.white,
            onSelected: onAction,
            icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
            itemBuilder: (_) => [
              // Opsi untuk mengubah data kelas.
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              // Opsi untuk menghapus data kelas.
              const PopupMenuItem(value: 'delete', child: Text('Hapus')),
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
