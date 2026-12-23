import 'package:file_picker/file_picker.dart'; // Memilih berkas Excel dari perangkat.
import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter.

import '../../../models/jadwal_model.dart'; // Memakai model jadwal, hari, dan semester.
import '../../../services/jadwal_excel_importer.dart'; // Membaca dan memvalidasi isi file jadwal.
import '../../../services/jadwal_service.dart'; // Mengambil, menyimpan, dan menghapus jadwal.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.
import 'pratinjau_impor_jadwal_page.dart'; // Menampilkan hasil pembacaan sebelum impor.
import 'tambah_jadwal_page.dart'; // Membuka formulir tambah atau ubah jadwal.

// Pilihan tampilan jadwal yang tersedia di halaman.
enum _TampilanJadwal { daftar, mingguan }

// Halaman untuk melihat, memfilter, mengimpor, dan mengelola jadwal pelajaran.
class DataJadwalPage extends StatefulWidget {
  // Membuat halaman dengan key opsional dari Flutter.
  const DataJadwalPage({super.key});

  // Membuat state yang mengelola pilihan dan data jadwal.
  @override
  State<DataJadwalPage> createState() => _DataJadwalPageState();
}

class _DataJadwalPageState extends State<DataJadwalPage> {
  // Controller untuk kolom pencarian jadwal.
  final _searchController = TextEditingController();
  // Tahun ajaran yang sedang ditampilkan.
  String _tahunAjaran = JadwalService.tahunAjaranTersedia.first;
  // Semester yang sedang ditampilkan.
  Semester _semester = Semester.ganjil;
  // Filter hari, null berarti semua hari.
  HariSekolah? _filterHari;
  // Filter kelas, null berarti semua kelas.
  String? _filterKelas;
  // Tampilan daftar atau mingguan yang sedang dipilih.
  _TampilanJadwal _tampilan = _TampilanJadwal.daftar;
  // Menandakan proses hapus semua sedang berjalan.
  bool _isDeletingAll = false;

  @override
  void initState() {
    // Jalankan inisialisasi bawaan State.
    super.initState();
    // Sinkronkan periode aktif dengan data jadwal yang tersimpan.
    _muatJadwalApi();
  }

  /// Memuat jadwal dari API dan memilih tahun ajaran yang tersedia.
  Future<void> _muatJadwalApi() async {
    try {
      // Ambil semua jadwal yang tersimpan.
      final list = await JadwalService.instance.ambilJadwalApi();
      // Jangan memperbarui state jika halaman sudah ditutup.
      if (!mounted) return;
      if (list.isNotEmpty) {
        // Kumpulkan tahun ajaran yang ditemukan pada data jadwal.
        final years = list.map((e) => e.tahunAjaran).toSet();
        setState(() {
          // Pilih tahun pertama jika tahun yang aktif tidak ada pada data.
          if (!years.contains(_tahunAjaran)) {
            _tahunAjaran = years.first;
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    // Lepaskan controller pencarian saat halaman ditutup.
    _searchController.dispose();
    // Jalankan pembersihan bawaan State.
    super.dispose();
  }

  /// Membuka formulir tambah atau ubah jadwal.
  Future<void> _openForm({JadwalPelajaran? jadwal}) async {
    // Tunggu hasil formulir; true berarti jadwal berhasil disimpan.
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TambahJadwalPage(
          tahunAjaran: _tahunAjaran,
          semester: _semester,
          kelas: jadwal?.kelas ?? _filterKelas,
          hari: jadwal?.hari ?? _filterHari ?? HariSekolah.senin,
          jadwal: jadwal,
        ),
      ),
    );
    // Segarkan tampilan jika ada perubahan dan halaman masih aktif.
    if (saved == true && mounted) setState(() {});
  }

  /// Memvalidasi lalu menambahkan tahun ajaran baru ke daftar.
  Future<void> _tambahTahunAjaran() async {
    // Kunci untuk memvalidasi input pada dialog.
    final formKey = GlobalKey<FormState>();
    // Menyimpan teks yang sedang dimasukkan pengguna.
    var inputTahunAjaran = '';
    // Tampilkan dialog untuk meminta tahun ajaran baru.
    final tahunAjaran = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        title: Text('Tambah tahun ajaran', style: AppTextStyle.headingSmall),
        content: Form(
          key: formKey,
          child: TextFormField(
            autofocus: true,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Tahun ajaran',
              hintText: '2028/2029',
              helperText: 'Masukkan dua tahun berurutan.',
            ),
            onChanged: (value) => inputTahunAjaran = value,
            validator: (value) {
              // Hilangkan spasi sebelum memeriksa format tahun.
              final normalized = value?.trim() ?? '';
              // Tahun ajaran harus berformat empat digit/empat digit.
              final match = RegExp(r'^(\d{4})/(\d{4})$').firstMatch(normalized);
              if (match == null) {
                return 'Gunakan format YYYY/YYYY.';
              }
              // Ambil tahun awal dan akhir dari hasil pencocokan format.
              final start = int.parse(match.group(1)!);
              final end = int.parse(match.group(2)!);
              // Pastikan tahun akhir tepat satu tahun setelah tahun awal.
              if (end != start + 1) {
                return 'Tahun harus berurutan, misalnya 2028/2029.';
              }
              // Tolak tahun ajaran yang sudah terdaftar.
              if (JadwalService.instance.daftarTahunAjaran.contains(
                normalized,
              )) {
                return 'Tahun ajaran tersebut sudah tersedia.';
              }
              // Kembalikan null jika nilai lolos seluruh pemeriksaan.
              return null;
            },
            onFieldSubmitted: (_) {
              // Simpan dari keyboard hanya jika input valid.
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, inputTahunAjaran.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              // Simpan dari tombol hanya jika input valid.
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, inputTahunAjaran.trim());
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    // Berhenti jika dialog dibatalkan atau halaman sudah tidak aktif.
    if (tahunAjaran == null || !mounted) return;

    try {
      // Tambahkan tahun ajaran melalui layanan.
      final added = await JadwalService.instance.tambahTahunAjaran(tahunAjaran);
      // Jangan mengakses UI jika halaman sudah ditutup.
      if (!mounted) return;
      if (!added) {
        // Beri tahu pengguna jika tahun sudah terdaftar.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tahun ajaran tersebut sudah tersedia.'),
          ),
        );
        return;
      }
      // Jadikan tahun baru sebagai periode aktif.
      setState(() => _tahunAjaran = tahunAjaran);
      // Beri tahu pengguna bahwa tahun berhasil ditambahkan.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tahun ajaran $tahunAjaran berhasil ditambahkan.'),
        ),
      );
    } on FormatException catch (error) {
      // Tampilkan pesan khusus untuk format tahun yang tidak valid.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tahun ajaran tidak valid: ${error.message}')),
      );
    } catch (error) {
      // Tampilkan pesan jika penyimpanan tahun mengalami kegagalan lain.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tahun ajaran gagal disimpan: $error')),
      );
    }
  }

  /// Memilih file Excel, menampilkan pratinjau, lalu mengimpor jadwal.
  Future<void> _pilihFileExcel() async {
    try {
      // Buka pemilih berkas dan batasi pilihan ke file Excel .xlsx.
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      // Berhenti jika pemilihan dibatalkan atau halaman ditutup.
      if (file == null || !mounted) return;

      // Baca byte file dan ubah isinya menjadi data jadwal.
      final bytes = await file.readAsBytes();
      final parsed = JadwalExcelImporter.parse(bytes);
      // Jangan lanjut jika halaman sudah ditutup.
      if (!mounted) return;

      // Buka pratinjau agar pengguna dapat memeriksa sebelum impor.
      final imported = await Navigator.push<int>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              PratinjauImporJadwalPage(hasil: parsed, namaFile: file.name),
        ),
      );
      // Berhenti jika pratinjau dibatalkan atau halaman sudah ditutup.
      if (imported == null || !mounted) return;
      // Perbarui periode dan hapus filter setelah impor selesai.
      setState(() {
        _tahunAjaran = parsed.tahunAjaran;
        _semester = parsed.semester;
        _filterHari = null;
        _filterKelas = null;
      });
      // Tampilkan jumlah jadwal yang berhasil diimpor.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$imported jadwal berhasil diimpor.')),
      );
    } on FormatException catch (error) {
      // Tampilkan pesan khusus jika isi atau format file tidak sesuai.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Format file tidak sesuai: ${error.message}')),
      );
    } catch (error) {
      // Tampilkan pesan untuk kegagalan lain saat membuka file.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File jadwal gagal dibuka: $error')),
      );
    }
  }

  /// Meminta konfirmasi lalu menghapus satu jadwal.
  Future<void> _hapusJadwal(JadwalPelajaran jadwal) async {
    // Tampilkan rincian jadwal agar pengguna dapat memastikan pilihannya.
    final confirmed = await showDialog<bool>(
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
              'Hapus Jadwal?',
              textAlign: TextAlign.center,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${jadwal.mataPelajaran} · ${jadwal.hari.label} · ${jadwal.tampilanWaktu}',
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
    // Hapus hanya jika disetujui dan halaman masih aktif.
    if (confirmed != true || !mounted) return;

    try {
      // Hapus jadwal melalui layanan.
      await JadwalService.instance.hapus(jadwal.id);
      // Segarkan halaman setelah penghapusan.
      if (mounted) setState(() {});
    } catch (error) {
      // Jangan tampilkan notifikasi jika halaman sudah ditutup.
      if (!mounted) return;
      // Beri tahu pengguna jika jadwal gagal dihapus.
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Jadwal gagal dihapus: $error')));
    }
  }

  /// Meminta konfirmasi lalu menghapus seluruh jadwal yang tersimpan.
  Future<void> _hapusSemuaJadwal() async {
    // Konfirmasi bahwa penghapusan mencakup semua periode.
    final confirmed = await showDialog<bool>(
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
                Icons.delete_sweep_outlined,
                color: AppColors.error,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Hapus Semua Jadwal?',
              textAlign: TextAlign.center,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Semua jadwal dari seluruh tahun ajaran dan semester akan dihapus permanen.',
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
                      'Hapus Semua',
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
    // Lanjutkan hanya jika pengguna menyetujui.
    if (confirmed != true || !mounted) return;

    // Tampilkan status proses dan cegah tindakan berulang.
    setState(() => _isDeletingAll = true);
    try {
      // Hapus seluruh jadwal dan ambil jumlah yang berhasil dihapus.
      final deleted = await JadwalService.instance.hapusSemua();
      // Jangan memperbarui UI jika halaman sudah ditutup.
      if (!mounted) return;
      // Akhiri status proses, kosongkan filter, dan hapus teks pencarian.
      setState(() {
        _isDeletingAll = false;
        _filterHari = null;
        _filterKelas = null;
        _searchController.clear();
      });
      // Tampilkan jumlah jadwal yang sudah dihapus.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$deleted jadwal berhasil dihapus.')),
      );
    } catch (error) {
      // Jangan memperbarui UI jika halaman sudah ditutup.
      if (!mounted) return;
      // Akhiri status proses setelah terjadi kegagalan.
      setState(() => _isDeletingAll = false);
      // Beri tahu pengguna jika penghapusan gagal.
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Jadwal gagal dihapus: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ambil jadwal sesuai tahun ajaran dan semester aktif.
    final schedules = JadwalService.instance.semuaJadwal(
      tahunAjaran: _tahunAjaran,
      semester: _semester,
    );
    // Susun daftar kelas unik yang tersedia pada jadwal periode ini.
    final classes =
        schedules
            .map((item) => item.kelas)
            .whereType<String>()
            .where((item) => item.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    // Terapkan filter hari, kelas, dan teks pencarian.
    final filtered = schedules.where((item) {
      if (_filterHari != null && item.hari != _filterHari) return false;
      if (_filterKelas != null && item.kelas != _filterKelas) return false;
      final query = _searchController.text.trim().toLowerCase();
      // Cari teks pada nama mapel, guru, kode mapel, atau nama kelas.
      return query.isEmpty ||
          item.mataPelajaran.toLowerCase().contains(query) ||
          item.guru.toLowerCase().contains(query) ||
          (item.kodeMapel?.toLowerCase().contains(query) ?? false) ||
          (item.kelas?.toLowerCase().contains(query) ?? false);
    }).toList();
    // Hitung hari dan mata pelajaran unik untuk ringkasan.
    final days = filtered.map((item) => item.hari).toSet();
    final subjects = filtered.map((item) => item.mataPelajaran).toSet();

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
                padding: const EdgeInsets.fromLTRB(8, 10, 12, 16),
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
                            'Jadwal',
                            style: AppTextStyle.headingSmall.copyWith(
                              fontSize: 19,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${schedules.length} jadwal pelajaran',
                            style: AppTextStyle.bodySmall.copyWith(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _pilihFileExcel,
                      icon: const Icon(Icons.upload_file_outlined, size: 16),
                      label: const Text('Impor'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: const Size(0, 34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                    if (JadwalService.instance.jumlahJadwalTersimpan > 0) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Hapus semua jadwal',
                        onPressed: _isDeletingAll ? null : _hapusSemuaJadwal,
                        icon: _isDeletingAll
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.delete_sweep_outlined,
                                color: Colors.white,
                              ),
                      ),
                    ],
                    IconButton(
                      tooltip: 'Tambah jadwal',
                      onPressed: _openForm,
                      icon: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                const SizedBox(height: 14),
                // Pilihan periode (Tahun Ajaran & Semester)
                Row(
                  children: [
                    // Pilih tahun ajaran dan sediakan tombol untuk menambah tahun.
                    Expanded(
                      flex: 3,
                      child: _Selector<String>(
                        label: 'Tahun ajaran',
                        value: _tahunAjaran,
                        items: JadwalService.instance.daftarTahunAjaran,
                        // Ganti periode dan kosongkan filter kelas lama.
                        onChanged: (value) => setState(() {
                          _tahunAjaran = value!;
                          _filterKelas = null;
                        }),
                        trailing: IconButton(
                          // Buka dialog untuk menambahkan tahun ajaran.
                          tooltip: 'Tambah tahun ajaran',
                          onPressed: _tambahTahunAjaran,
                          icon: const Icon(
                            Icons.add_circle_outline,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Pilih semester yang akan ditampilkan.
                    Expanded(
                      flex: 2,
                      child: _Selector<Semester>(
                        label: 'Semester',
                        value: _semester,
                        items: Semester.values,
                        itemLabel: (value) => value.label,
                        // Ganti semester dan kosongkan filter kelas lama.
                        onChanged: (value) => setState(() {
                          _semester = value!;
                          _filterKelas = null;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Bar ringkasan statistik dibungkus kartu putih agar terlihat rapi & sejajar
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      // Tampilkan jumlah jadwal hasil filter.
                      _Statistic(count: '${filtered.length}', label: 'jadwal'),
                      Container(width: 1, height: 20, color: AppColors.border),
                      // Tampilkan jumlah hari yang memiliki hasil.
                      _Statistic(count: '${days.length}', label: 'hari'),
                      Container(width: 1, height: 20, color: AppColors.border),
                      // Tampilkan jumlah mata pelajaran unik pada hasil.
                      _Statistic(count: '${subjects.length}', label: 'mapel'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Kolom pencarian dengan ukuran teks dan border yang seragam
                TextField(
                  controller: _searchController,
                  // Bangun ulang daftar setiap kali kata kunci berubah.
                  onChanged: (_) => setState(() {}),
                  style: AppTextStyle.bodyLarge.copyWith(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Cari mata pelajaran atau guru',
                    hintStyle: AppTextStyle.hint.copyWith(fontSize: 13),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            // Hapus kata kunci pencarian.
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close, size: 20),
                          ),
                    filled: true,
                    fillColor: AppColors.white,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Baris filter Hari, Kelas, dan tombol ganti tampilan (Daftar / Mingguan)
                Row(
                  children: [
                    // Filter jadwal berdasarkan hari.
                    Expanded(
                      child: _FilterDropdown<HariSekolah?>(
                        value: _filterHari,
                        label: _filterHari?.label ?? 'Semua hari',
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Semua hari'),
                          ),
                          ...HariSekolah.values.map(
                            (hari) => DropdownMenuItem(
                              value: hari,
                              child: Text(hari.label),
                            ),
                          ),
                        ],
                        // Perbarui hari yang dipilih.
                        onChanged: (value) =>
                            setState(() => _filterHari = value),
                      ),
                    ),
                    if (classes.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      // Tampilkan filter kelas jika ada kelas pada periode ini.
                      Expanded(
                        child: _FilterDropdown<String?>(
                          value: _filterKelas,
                          label: _filterKelas ?? 'Semua kelas',
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Semua kelas'),
                            ),
                            ...classes.map(
                              (kelas) => DropdownMenuItem(
                                value: kelas,
                                child: Text(kelas),
                              ),
                            ),
                          ],
                          // Perbarui kelas yang dipilih.
                          onChanged: (value) =>
                              setState(() => _filterKelas = value),
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    // Tombol switcher mode tampilan dibuat compact agar dropdown filter tidak terpotong
                    SegmentedButton<_TampilanJadwal>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        backgroundColor: AppColors.white,
                        selectedBackgroundColor: AppColors.primaryLight,
                        selectedForegroundColor: AppColors.primaryDark,
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      segments: const [
                        ButtonSegment(
                          value: _TampilanJadwal.daftar,
                          icon: Icon(Icons.view_agenda_outlined, size: 18),
                        ),
                        ButtonSegment(
                          value: _TampilanJadwal.mingguan,
                          icon: Icon(
                            Icons.calendar_view_week_outlined,
                            size: 18,
                          ),
                        ),
                      ],
                      selected: {_tampilan},
                      // Simpan pilihan tampilan daftar atau mingguan.
                      onSelectionChanged: (value) =>
                          setState(() => _tampilan = value.first),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            // Tampilkan pesan kosong atau tampilan jadwal sesuai mode.
            child: filtered.isEmpty
                ? _EmptySchedule(
                    hasSchedules: schedules.isNotEmpty,
                    onImport: _pilihFileExcel,
                    onAdd: _openForm,
                  )
                : _tampilan == _TampilanJadwal.daftar
                ? _ScheduleList(
                    schedules: filtered,
                    onEdit: (jadwal) => _openForm(jadwal: jadwal),
                    onDelete: _hapusJadwal,
                  )
                : _WeeklySchedule(
                    schedules: filtered,
                    onEdit: (jadwal) => _openForm(jadwal: jadwal),
                    onDelete: _hapusJadwal,
                  ),
          ),
        ],
      ),
    ),
        ],
      ),
    );
  }
}

// Dropdown untuk memilih tahun ajaran atau semester dengan gaya seragam.
class _Selector<T> extends StatelessWidget {
  // Label yang ditampilkan untuk dropdown.
  final String label;
  // Nilai yang sedang dipilih.
  final T value;
  // Daftar nilai yang tersedia.
  final List<T> items;
  // Fungsi opsional untuk mengubah nilai menjadi label yang mudah dibaca.
  final String Function(T)? itemLabel;
  // Callback saat pilihan berubah.
  final ValueChanged<T?> onChanged;
  // Widget tambahan opsional di sisi kanan dropdown.
  final Widget? trailing;

  // Membuat selector dengan nilai dan pilihan yang diberikan.
  const _Selector({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.itemLabel,
    this.trailing,
  });

  @override
  // Tampilkan dropdown dan label dalam dekorasi input.
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      labelStyle: AppTextStyle.label.copyWith(
        fontSize: 12,
        color: AppColors.textSecondary,
      ),
      filled: true,
      fillColor: AppColors.white,
      // Padding vertikal 10px agar tinggi kotak selector sejajar dengan kolom pencarian (~44px)
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    ),
    child: Row(
      children: [
        // Gunakan sisa ruang untuk dropdown.
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              // Tampilkan pilihan saat ini.
              value: value,
              // Lebarkan dropdown dan rapatkan tinggi kontrolnya.
              isExpanded: true,
              isDense: true,
              dropdownColor: AppColors.white,
              // Gunakan Inter 13px agar ukuran teks dropdown konsisten dengan halaman lain
              style: AppTextStyle.bodyLarge.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              // Teruskan perubahan pilihan ke halaman induk.
              onChanged: onChanged,
              // Ubah setiap nilai menjadi item dropdown.
              items: items
                  .map(
                    (item) => DropdownMenuItem<T>(
                      value: item,
                      child: Text(
                        // Gunakan formatter jika tersedia, selain itu tampilkan nilai.
                        itemLabel?.call(item) ?? item.toString(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        // Tambahkan tombol atau widget opsional di sisi kanan.
        ?trailing,
      ],
    ),
  );
}

// Dropdown untuk memfilter jadwal berdasarkan hari atau kelas.
class _FilterDropdown<T> extends StatelessWidget {
  // Nilai filter yang aktif.
  final T value;
  // Label yang ditampilkan pada tombol dropdown.
  final String label;
  // Item pilihan yang tersedia.
  final List<DropdownMenuItem<T>> items;
  // Callback saat filter berubah.
  final ValueChanged<T?> onChanged;

  // Membuat filter dengan nilai, label, daftar item, dan callback.
  const _FilterDropdown({
    required this.value,
    required this.label,
    required this.items,
    required this.onChanged,
  });

  @override
  // Tampilkan pilihan filter dengan label yang tetap mudah dibaca.
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      filled: true,
      fillColor: AppColors.white,
      // Padding vertikal 10px agar tinggi dropdown filter seragam dengan selector & kolom pencarian
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        // Gunakan nilai filter yang sedang aktif.
        value: value,
        isExpanded: true,
        isDense: true,
        // Atur ukuran ikon panah dan warna dropdown.
        iconSize: 20,
        dropdownColor: AppColors.white,
        style: AppTextStyle.bodyMedium.copyWith(
          fontSize: 13,
          color: AppColors.textPrimary,
        ),
        // Teruskan nilai baru ke state halaman.
        onChanged: onChanged,
        // Berikan daftar pilihan ke dropdown.
        items: items,
        // Bentuk label terpilih agar tetap rata kiri dan tidak meluber.
        selectedItemBuilder: (_) => items
            .map(
              (item) => Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodyMedium.copyWith(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    ),
  );
}

// Menampilkan satu angka ringkasan dan keterangannya.
class _Statistic extends StatelessWidget {
  // Nilai statistik yang ditampilkan.
  final String count;
  // Keterangan untuk nilai statistik.
  final String label;

  // Membuat statistik dari nilai dan keterangannya.
  const _Statistic({required this.count, required this.label});

  @override
  // Susun angka dan label secara mendatar.
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        // Tampilkan angka statistik dengan penekanan visual.
        count,
        style: AppTextStyle.headingSmall.copyWith(
          color: AppColors.primaryDark,
          fontSize: 15,
        ),
      ),
      const SizedBox(width: 5),
      Text(
        // Tampilkan jenis statistik, seperti jadwal, hari, atau mapel.
        label,
        // Gunakan 12px agar proporsional dengan angkanya (sebelumnya 10px terlalu kecil)
        style: AppTextStyle.bodyMedium.copyWith(
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      ),
    ],
  );
}

class _ScheduleList extends StatelessWidget {
  // Jadwal yang telah melewati filter halaman.
  final List<JadwalPelajaran> schedules;
  // Callback ketika pengguna memilih untuk mengubah jadwal.
  final ValueChanged<JadwalPelajaran> onEdit;
  // Callback ketika pengguna memilih untuk menghapus jadwal.
  final ValueChanged<JadwalPelajaran> onDelete;

  // Membuat daftar jadwal dengan callback tindakan.
  const _ScheduleList({
    required this.schedules,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  // Kelompokkan kartu jadwal berdasarkan hari.
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
    children: [
      // Lewati hari yang tidak memiliki jadwal hasil filter.
      for (final day in HariSekolah.values)
        if (schedules.any((item) => item.hari == day)) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
            child: Text(
              // Tampilkan nama hari dan jumlah jadwal pada hari tersebut.
              '${day.label.toUpperCase()} · '
              '${schedules.where((item) => item.hari == day).length} jadwal',
              style: AppTextStyle.headingSmall.copyWith(fontSize: 14),
            ),
          ),
          ...schedules
              // Ambil jadwal yang cocok dengan hari saat ini.
              .where((item) => item.hari == day)
              .map(
                // Tampilkan setiap jadwal sebagai kartu dengan aksinya.
                (item) => _ScheduleCard(
                  jadwal: item,
                  onEdit: () => onEdit(item),
                  onDelete: () => onDelete(item),
                ),
              ),
        ],
    ],
  );
}

// Tampilan mingguan menyusun jadwal per hari dalam kolom horizontal.
class _WeeklySchedule extends StatelessWidget {
  // Jadwal yang telah melewati filter halaman.
  final List<JadwalPelajaran> schedules;
  // Callback untuk mengubah jadwal.
  final ValueChanged<JadwalPelajaran> onEdit;
  // Callback untuk menghapus jadwal.
  final ValueChanged<JadwalPelajaran> onDelete;

  // Membuat tampilan mingguan dengan callback tindakan jadwal.
  const _WeeklySchedule({
    required this.schedules,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  // Sediakan gulir vertikal dan horizontal untuk seluruh kolom hari.
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Buat kolom hanya untuk hari yang memiliki jadwal.
          for (final day in HariSekolah.values)
            if (schedules.any((item) => item.hari == day)) ...[
              // Lebar kolom 295px memberi ruang lebih lega untuk teks di setiap kartu hari
              SizedBox(
                width: 295,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header hari dilengkapi jumlah jadwal di hari tersebut
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                        child: Row(
                          children: [
                            Text(
                              // Tampilkan nama hari pada kepala kolom.
                              day.label,
                              style: AppTextStyle.headingSmall.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              // Tampilkan jumlah jadwal pada hari tersebut.
                              '${schedules.where((item) => item.hari == day).length} jadwal',
                              style: AppTextStyle.bodyMedium.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final item in schedules.where(
                        (item) => item.hari == day,
                      ))
                        // Buat kartu untuk setiap jadwal pada hari ini.
                        _ScheduleCard(
                          jadwal: item,
                          onEdit: () => onEdit(item),
                          onDelete: () => onDelete(item),
                        ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    ),
  );
}

// Kartu item jadwal disusun vertikal agar teks mata pelajaran & guru mendapat lebar penuh
// dan tidak terpotong di tampilan Daftar maupun Mingguan:
// Baris 1: Pill Waktu + Badge Kelas + Tombol menu (Edit/Hapus)
// Baris 2: Nama mata pelajaran (lebar penuh)
// Baris 3: Nama guru (lebar penuh)
// Baris 4: Kode mapel & nama ruang
class _ScheduleCard extends StatelessWidget {
  // Rincian jadwal yang akan ditampilkan.
  final JadwalPelajaran jadwal;
  // Callback untuk membuka formulir ubah.
  final VoidCallback onEdit;
  // Callback untuk meminta konfirmasi penghapusan.
  final VoidCallback onDelete;

  // Membuat kartu jadwal beserta callback tindakan.
  const _ScheduleCard({
    required this.jadwal,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Gabungkan informasi tambahan (Kode Mapel dan Ruang) untuk baris paling bawah
    final infoTambahan = <String>[
      // Tambahkan kode mapel jika tersedia.
      if (jadwal.kodeMapel != null && jadwal.kodeMapel!.isNotEmpty)
        'Kode ${jadwal.kodeMapel}',
      // Tambahkan nama ruang jika tersedia.
      if (jadwal.ruang != null && jadwal.ruang!.isNotEmpty) jadwal.ruang!,
    ];

    return Container(
      // Atur jarak, latar, sudut, garis, dan bayangan kartu.
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: Pill waktu di kiri, badge kelas di sebelahnya, dan tombol menu di kanan
          Row(
            children: [
              // Tampilkan rentang waktu jadwal.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  jadwal.tampilanWaktu,
                  style: AppTextStyle.bodyMedium.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              if (jadwal.kelas != null && jadwal.kelas!.isNotEmpty) ...[
                const SizedBox(width: 8),
                // Tampilkan kelas jika jadwal terkait dengan kelas tertentu.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Kelas ${jadwal.kelas}',
                    style: AppTextStyle.bodyMedium.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              // Sediakan menu untuk mengubah atau menghapus jadwal.
              PopupMenuButton<String>(
                color: AppColors.white,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                iconSize: 20,
                onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Baris 2: Nama mata pelajaran mendapat lebar penuh sehingga tidak terpotong
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              // Tampilkan nama mata pelajaran maksimal dua baris.
              jadwal.mataPelajaran,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.headingSmall.copyWith(fontSize: 14.5),
            ),
          ),
          const SizedBox(height: 4),
          // Baris 3: Nama guru dengan lebar penuh
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              // Tampilkan nama guru pada baris tersendiri.
              jadwal.guru,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.bodyMedium.copyWith(
                fontSize: 12.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          // Baris 4: Kode mapel & nama ruang (jika ada)
          if (infoTambahan.isNotEmpty) ...[
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                // Gabungkan kode mapel dan ruang yang tersedia.
                infoTambahan.join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.bodyMedium.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptySchedule extends StatelessWidget {
  // Menandakan apakah data jadwal ada sebelum filter diterapkan.
  final bool hasSchedules;
  // Callback untuk memulai impor jadwal.
  final VoidCallback onImport;
  // Callback untuk menambahkan jadwal secara manual.
  final VoidCallback onAdd;

  // Membuat tampilan kosong dengan opsi tindakan.
  const _EmptySchedule({
    required this.hasSchedules,
    required this.onImport,
    required this.onAdd,
  });

  @override
  // Tampilkan pesan yang sesuai dan opsi tambah/impor jika periode kosong.
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.event_note_outlined,
            size: 48,
            color: AppColors.textHint,
          ),
          const SizedBox(height: 12),
          Text(
            // Bedakan hasil filter kosong dari periode tanpa jadwal sama sekali.
            hasSchedules
                ? 'Tidak ada jadwal yang cocok dengan pencarian atau filter.'
                : 'Belum ada jadwal untuk periode ini.',
            textAlign: TextAlign.center,
            style: AppTextStyle.bodyLarge.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (!hasSchedules) ...[
            const SizedBox(height: 16),
            // Tampilkan tindakan impor dan tambah hanya jika belum ada jadwal.
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  // Jalankan impor dari tampilan kosong.
                  onPressed: onImport,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Impor Excel'),
                ),
                FilledButton.icon(
                  // Buka formulir untuk menambah jadwal.
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah jadwal'),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
