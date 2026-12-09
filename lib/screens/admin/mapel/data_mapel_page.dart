import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter yang dipakai halaman.

import '../../../models/mapel_model.dart'; // Memakai model untuk menyimpan data mata pelajaran.
import '../../../services/master_data_service.dart'; // Memakai layanan untuk mengambil dan mengubah data.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.
import 'tambah_mapel_page.dart'; // Membuka formulir tambah atau ubah mata pelajaran.

// Halaman daftar mata pelajaran yang dapat dicari dan dikelola.
class DataMapelPage extends StatefulWidget {
  // Membuat halaman dengan key opsional dari Flutter.
  const DataMapelPage({super.key});

  // Membuat state untuk menyimpan data dan kondisi halaman.
  @override
  State<DataMapelPage> createState() => _DataMapelPageState();
}

// Mengelola daftar mata pelajaran, pencarian, serta tindakan pengguna.
class _DataMapelPageState extends State<DataMapelPage> {
  // Daftar mata pelajaran yang diterima dari layanan.
  List<MapelItem> _mapelList = [];
  // Menandakan bahwa data sedang dimuat.
  bool _isLoading = true;
  // Menyimpan pesan jika pengambilan data gagal.
  String? _errorMessage;

  // Controller untuk kolom pencarian.
  final TextEditingController _searchController = TextEditingController();
  // Kata kunci yang dipakai untuk menyaring daftar.
  String _keyword = '';

  @override
  void initState() {
    // Jalankan inisialisasi bawaan State.
    super.initState();
    // Ambil data mata pelajaran dari server saat halaman pertama kali dibuka.
    _fetchMapel();
  }

  @override
  void dispose() {
    // Lepaskan controller ketika halaman tidak lagi digunakan.
    _searchController.dispose();
    // Jalankan pembersihan bawaan State.
    super.dispose();
  }

  /// Mengambil daftar mata pelajaran dari API melalui MasterDataService.
  Future<void> _fetchMapel() async {
    // Tampilkan indikator pemuatan dan hapus pesan error sebelumnya.
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      // Minta daftar mata pelajaran terbaru dari layanan.
      final items = await MasterDataService.instance.fetchMapel();
      // Jangan perbarui UI jika halaman sudah ditutup.
      if (!mounted) return;
      // Simpan hasil dan hentikan indikator pemuatan.
      setState(() {
        _mapelList = items;
        _isLoading = false;
      });
    } catch (e) {
      // Jangan perbarui UI jika halaman sudah ditutup.
      if (!mounted) return;
      // Simpan pesan error yang lebih ringkas dan hentikan pemuatan.
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  /// Menyaring daftar mapel berdasarkan kata kunci pada nama, kode, atau kelompok.
  List<MapelItem> get _filtered => _mapelList.where((mapel) {
    // Normalisasi kata kunci agar pencarian tidak sensitif huruf besar-kecil.
    final keyword = _keyword.trim().toLowerCase();
    // Cocokkan kata kunci dengan nama, kode, atau kelompok mata pelajaran.
    return mapel.nama.toLowerCase().contains(keyword) ||
        mapel.kode.toLowerCase().contains(keyword) ||
        mapel.kelompok.toLowerCase().contains(keyword);
    // Ubah hasil penyaringan menjadi daftar.
  }).toList();

  /// Membuka form tambah/ubah mapel, lalu mengirim hasilnya ke API (create/update).
  Future<void> _openForm({MapelItem? mapel}) async {
    // Buka formulir; nilai mapel null menandakan penambahan data baru.
    final result = await Navigator.push<MapelItem>(
      context,
      MaterialPageRoute(builder: (_) => TambahMapelPage(mapel: mapel)),
    );
    // Abaikan hasil jika halaman ditutup atau formulir tidak mengirim data.
    if (!mounted || result == null) return;

    try {
      // Buat mata pelajaran jika formulir dibuka tanpa data awal.
      if (mapel == null) {
        await MasterDataService.instance.createMapel(result);
        // Periksa bahwa halaman masih aktif sebelum menampilkan notifikasi.
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mata pelajaran berhasil ditambahkan')),
        );
      // Perbarui mata pelajaran lama jika ID-nya tersedia.
      } else if (mapel.id != null) {
        await MasterDataService.instance.updateMapel(mapel.id!, result);
        // Periksa bahwa halaman masih aktif sebelum menampilkan notifikasi.
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mata pelajaran berhasil diperbarui')),
        );
      }
      // Ambil ulang daftar agar perubahan langsung terlihat.
      _fetchMapel();
    } catch (e) {
      // Jangan tampilkan notifikasi jika halaman sudah tidak aktif.
      if (!mounted) return;
      // Tampilkan pesan kegagalan dengan warna error aplikasi.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  /// Meminta konfirmasi lalu menghapus mata pelajaran yang dipilih.
  Future<void> _confirmDelete(MapelItem mapel) async {
    // Tampilkan dialog untuk memastikan pengguna memang ingin menghapus data.
    final hapus = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        // Jelaskan bahwa dialog ini untuk menghapus mata pelajaran.
        title: Text('Hapus Mata Pelajaran', style: AppTextStyle.headingSmall),
        // Tampilkan nama mata pelajaran yang akan dihapus.
        content: Text(
          'Yakin ingin menghapus ${mapel.nama}?',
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
    // Hapus hanya jika disetujui dan data memiliki ID.
    if (hapus == true && mounted && mapel.id != null) {
      try {
        // Kirim permintaan penghapusan ke layanan data.
        await MasterDataService.instance.deleteMapel(mapel.id!);
        // Periksa bahwa halaman masih aktif sebelum mengakses UI.
        if (!mounted) return;
        // Beri tahu pengguna bahwa data berhasil dihapus.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mata pelajaran berhasil dihapus')),
        );
        // Muat ulang daftar terbaru.
        _fetchMapel();
      } catch (e) {
        // Jangan tampilkan notifikasi jika halaman sudah tidak aktif.
        if (!mounted) return;
        // Tampilkan pesan kegagalan penghapusan.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  /// Mengubah status aktif/nonaktif mata pelajaran dan menyimpannya ke server.
  Future<void> _toggleStatus(MapelItem mapel) async {
    // Status tidak dapat diubah jika data belum memiliki ID.
    if (mapel.id == null) return;
    // Buat salinan mata pelajaran dengan status yang dibalik.
    final updated = mapel.copyWith(aktif: !mapel.aktif);
    try {
      // Simpan status baru ke server.
      await MasterDataService.instance.updateMapel(mapel.id!, updated);
      // Pastikan halaman masih aktif sebelum menampilkan hasil.
      if (!mounted) return;
      // Beri tahu pengguna apakah mapel diaktifkan atau dinonaktifkan.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.aktif
                ? '${mapel.nama} diaktifkan'
                : '${mapel.nama} dinonaktifkan',
          ),
        ),
      );
      // Ambil ulang daftar agar status terbaru ditampilkan.
      _fetchMapel();
    } catch (e) {
      // Jangan tampilkan notifikasi jika halaman sudah tidak aktif.
      if (!mounted) return;
      // Tampilkan pesan kegagalan saat memperbarui status.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _handleAction(MapelItem mapel, String action) {
    // Jalankan fungsi yang sesuai dengan tindakan pada menu.
    switch (action) {
      case 'edit':
        // Buka formulir dengan data mata pelajaran yang dipilih.
        _openForm(mapel: mapel);
      case 'status':
        // Balik status aktif mata pelajaran.
        _toggleStatus(mapel);
      case 'delete':
        // Minta konfirmasi sebelum menghapus data.
        _confirmDelete(mapel);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Siapkan daftar yang sudah disaring berdasarkan kata kunci.
    final data = _filtered;

    // Kerangka utama halaman dengan warna latar tema aplikasi.
    return Scaffold(
      backgroundColor: AppColors.background,
      // Bilah atas berisi navigasi, judul, dan tombol tambah.
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: 64,
        leading: IconButton(
          // Tampilkan tombol kembali ke halaman sebelumnya.
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.textPrimary,
            size: 28,
          ),
          // Tutup halaman saat tombol kembali ditekan.
          onPressed: () => Navigator.pop(context),
        ),
        // Tampilkan judul halaman daftar mata pelajaran.
        title: Text(
          'Mata Pelajaran',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 20),
        ),
        actions: [
          // Beri jarak tombol tambah dari sisi kanan bilah atas.
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: SizedBox(
                // Atur tinggi tombol tambah.
                height: 40,
                child: ElevatedButton(
                  // Buka formulir kosong untuk menambah mata pelajaran.
                  onPressed: () => _openForm(),
                  // Atur warna, ukuran, dan bentuk tombol.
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
      // Atur jarak konten dari tepi layar.
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          children: [
            // Bungkus kolom pencarian dengan dekorasi kartu.
            Container(
              // Tetapkan tinggi kolom pencarian.
              height: 54,
              decoration: _cardDecoration(radius: 12),
              // Kolom untuk menerima kata kunci pencarian.
              child: TextField(
                controller: _searchController,
                // Perbarui kata kunci saat pengguna mengetik.
                onChanged: (value) => setState(() => _keyword = value),
                style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  // Beri petunjuk tentang data yang dapat dicari.
                  hintText: 'Cari mata pelajaran...',
                  hintStyle: AppTextStyle.hint.copyWith(fontSize: 16),
                  // Tampilkan ikon pencarian di sisi kiri.
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 26,
                    color: AppColors.textPrimary,
                  ),
                  // Hilangkan garis batas bawaan input.
                  border: InputBorder.none,
                  // Atur jarak teks di dalam kolom pencarian.
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            // Beri jarak antara pencarian dan daftar.
            const SizedBox(height: 24),
            // Gunakan sisa tinggi halaman untuk status atau daftar.
            Expanded(
              // Tampilkan indikator saat data sedang dimuat.
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  // Tampilkan pesan error dan tombol untuk mencoba kembali.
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
                            onPressed: _fetchMapel,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    )
                  // Tampilkan informasi jika pencarian tidak menemukan hasil.
                  : data.isEmpty
                  ? Center(
                      child: Text(
                        'Mata pelajaran tidak ditemukan',
                        style: AppTextStyle.bodyMedium.copyWith(
                          fontSize: 16,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      // Muat ulang data saat daftar ditarik ke bawah.
                      onRefresh: _fetchMapel,
                      // Tampilkan mata pelajaran dengan jarak antar kartu.
                      child: ListView.separated(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: data.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          // Ambil data pada posisi yang sedang dibuat.
                          final mapel = data[index];
                          // Tampilkan kartu dan teruskan tindakan pengguna.
                          return _MapelCard(
                            mapel: mapel,
                            onAction: (action) => _handleAction(mapel, action),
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

// Kartu yang menampilkan informasi dan tindakan sebuah mata pelajaran.
class _MapelCard extends StatelessWidget {
  // Data mata pelajaran yang ditampilkan.
  final MapelItem mapel;
  // Callback untuk meneruskan pilihan menu ke halaman induk.
  final ValueChanged<String> onAction;

  // Membuat kartu dengan data dan callback yang wajib tersedia.
  const _MapelCard({required this.mapel, required this.onAction});

  @override
  // Susun informasi mapel, status, dan menu tindakan dalam satu kartu.
  Widget build(BuildContext context) => Container(
    // Atur jarak isi kartu dan dekorasinya.
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: _cardDecoration(),
    child: Row(
      children: [
        // Ikon dokumen sebagai penanda informasi mata pelajaran.
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: Color(0xFFE5E7EB),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.description,
            size: 28,
            color: Color(0xFF777777),
          ),
        ),
        // Pisahkan ikon dari informasi mata pelajaran.
        const SizedBox(width: 14),
        // Tampilkan nama, kode, dan kelompok mapel.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                // Tampilkan nama dengan maksimal dua baris.
                mapel.nama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.headingSmall.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 3),
              Text(
                // Gabungkan kode dan kelompok mata pelajaran.
                '${mapel.kode} · ${mapel.kelompok}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        // Tampilkan status aktif atau nonaktif.
        const SizedBox(width: 8),
        _StatusBadge(aktif: mapel.aktif),
        // Menu untuk mengubah data, status, atau menghapus mapel.
        PopupMenuButton<String>(
          color: AppColors.white,
          onSelected: onAction,
          icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
          itemBuilder: (_) => [
            // Pilihan untuk mengubah data mapel.
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            // Pilihan untuk membalik status aktif mapel.
            PopupMenuItem(
              value: 'status',
              child: Text(mapel.aktif ? 'Nonaktifkan' : 'Aktifkan'),
            ),
            // Pilihan untuk menghapus mapel.
            const PopupMenuItem(value: 'delete', child: Text('Hapus')),
          ],
        ),
      ],
    ),
  );
}

// Lencana yang menunjukkan apakah mata pelajaran sedang aktif.
class _StatusBadge extends StatelessWidget {
  // Status aktif menentukan teks, warna latar, dan warna tulisan.
  final bool aktif;

  // Membuat lencana dengan status yang akan ditampilkan.
  const _StatusBadge({required this.aktif});

  @override
  // Tampilkan teks status dengan warna sesuai kondisinya.
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      // Gunakan warna berbeda untuk status aktif dan nonaktif.
      color: aktif ? AppColors.primaryLight : const Color(0xFFFEE2E2),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      // Ubah label sesuai status mata pelajaran.
      aktif ? 'Aktif' : 'Nonaktif',
      style: AppTextStyle.bodySmall.copyWith(
        // Sesuaikan warna teks dan ketebalan dengan status.
        color: aktif ? AppColors.primaryDark : AppColors.error,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

// Membuat kartu putih dengan sudut membulat dan bayangan ringan.
BoxDecoration _cardDecoration({double radius = 14}) => BoxDecoration(
  // Gunakan warna putih dari palet aplikasi.
  color: AppColors.white,
  // Bulatkan sudut sesuai nilai yang diberikan.
  borderRadius: BorderRadius.circular(radius),
  // Tambahkan bayangan tipis di bawah kartu.
  boxShadow: const [
    BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 2)),
  ],
);
