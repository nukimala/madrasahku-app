import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter.

import '../../../models/jadwal_model.dart'; // Memakai data hasil pembacaan jadwal.
import '../../../services/jadwal_excel_importer.dart'; // Menyediakan hasil impor Excel.
import '../../../services/jadwal_service.dart'; // Menyimpan jadwal hasil impor.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.

// Halaman untuk memeriksa isi file jadwal sebelum mengganti data tersimpan.
class PratinjauImporJadwalPage extends StatefulWidget {
  // Hasil parsing Excel yang berisi jadwal, catatan, dan periode.
  final JadwalImportHasil hasil;
  // Nama berkas yang dipilih pengguna.
  final String namaFile;

  // Membuat pratinjau dengan hasil parsing dan nama file.
  const PratinjauImporJadwalPage({
    super.key,
    required this.hasil,
    required this.namaFile,
  });

  // Membuat state untuk mengelola proses konfirmasi impor.
  @override
  State<PratinjauImporJadwalPage> createState() =>
      _PratinjauImporJadwalPageState();
}

class _PratinjauImporJadwalPageState extends State<PratinjauImporJadwalPage> {
  // Mencegah pengiriman impor berulang dan menampilkan status proses.
  bool _isImporting = false;

  /// Meminta persetujuan lalu mengganti jadwal pada periode yang dipilih.
  Future<void> _konfirmasiImpor() async {
    // Pastikan pengguna memahami jadwal lama pada periode ini akan diganti.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text('Ganti jadwal?'),
        content: Text(
          'Jadwal ${widget.hasil.tahunAjaran} · ${widget.hasil.semester.label} '
          'yang tersimpan akan diganti dengan ${widget.hasil.jadwal.length} '
          'jadwal dari file ini.',
        ),
        actions: [
          // Tutup dialog tanpa melanjutkan proses impor.
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          // Setujui penggantian jadwal pada periode yang ditampilkan.
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ganti jadwal'),
          ),
        ],
      ),
    );
    // Batalkan jika pengguna menolak atau halaman sudah tidak aktif.
    if (confirmed != true || !mounted) return;

    // Tampilkan status impor sebelum mengirim data ke layanan.
    setState(() => _isImporting = true);
    try {
      // Ganti seluruh jadwal untuk tahun ajaran dan semester hasil impor.
      final imported = await JadwalService.instance.gantiJadwal(
        tahunAjaran: widget.hasil.tahunAjaran,
        semester: widget.hasil.semester,
        jadwalBaru: widget.hasil.jadwal,
      );
      // Kembalikan jumlah jadwal yang diimpor ke halaman sebelumnya.
      if (mounted) Navigator.pop(context, imported);
    } catch (error) {
      // Jangan memperbarui UI jika halaman sudah ditutup.
      if (!mounted) return;
      // Hentikan indikator dan tampilkan alasan impor gagal.
      setState(() => _isImporting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Impor gagal: $error')));
    }
  }

  @override
  // Bangun halaman pratinjau dan tombol untuk membatalkan atau mengganti jadwal.
  Widget build(BuildContext context) => Scaffold(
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
                  Text(
                    'Pratinjau Impor',
                    style: AppTextStyle.headingSmall.copyWith(
                      fontSize: 19,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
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
        children: [
          // Gunakan ruang utama untuk ringkasan dan contoh data impor.
          Expanded(
            // Daftar dapat digulir jika isi pratinjau melebihi layar.
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Tampilkan nama file dan lembar kerja yang dibaca.
                _FileCard(
                  fileName: widget.namaFile,
                  sheetName: widget.hasil.namaSheet,
                ),
                const SizedBox(height: 16),
                // Tampilkan jumlah jadwal terbaca dan catatan yang perlu diperiksa.
                Row(
                  children: [
                    Expanded(
                      // Ringkasan banyak jadwal yang berhasil dibaca.
                      child: _SummaryCard(
                        // Ubah jumlah menjadi teks untuk ditampilkan pada kartu.
                        value: '${widget.hasil.jadwal.length}',
                        label: 'Jadwal terbaca',
                        icon: Icons.event_note_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      // Ringkasan jumlah catatan yang perlu ditinjau.
                      child: _SummaryCard(
                        // Tampilkan jumlah catatan hasil pemeriksaan file.
                        value: '${widget.hasil.catatan.length}',
                        label: 'Perlu ditinjau',
                        icon: Icons.info_outline,
                        color: widget.hasil.catatan.isEmpty
                            ? AppColors.primary
                            : AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Jelaskan periode yang akan diganti saat impor dikonfirmasi.
                Container(
                  // Beri jarak isi dan latar kartu untuk informasi periode.
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Label bagian periode impor.
                      Text('Periode impor', style: AppTextStyle.label),
                      const SizedBox(height: 10),
                      Text(
                        // Tampilkan tahun ajaran dan semester tujuan.
                        '${widget.hasil.tahunAjaran} · Semester '
                        '${widget.hasil.semester.label}',
                        style: AppTextStyle.headingSmall.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        // Terangkan dampak impor serta sifat kelas dan ruang.
                        'Impor akan mengganti jadwal pada periode ini. '
                        'Kelas dan ruang bersifat opsional; jam pelajaran '
                        'ditampilkan sesuai isi file.',
                        style: AppTextStyle.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.hasil.catatan.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  // Tampilkan bagian catatan hanya jika ada yang perlu ditinjau.
                  Text(
                    'Perlu ditinjau',
                    style: AppTextStyle.headingSmall.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  ...widget.hasil.catatan
                      // Batasi jumlah catatan yang ditampilkan pada pratinjau.
                      .take(30)
                      // Sajikan setiap catatan sebagai baris informasi.
                      .map((catatan) => _NoteTile(text: catatan)),
                  // Beri tahu jika masih ada catatan di luar batas tampilan.
                  if (widget.hasil.catatan.length > 30)
                    Padding(
                      // Beri jarak sebelum keterangan catatan yang tidak ditampilkan.
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Dan ${widget.hasil.catatan.length - 30} catatan lainnya.',
                        style: AppTextStyle.bodySmall,
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                // Tampilkan sebagian jadwal sebagai contoh hasil impor.
                Text(
                  'Contoh jadwal',
                  style: AppTextStyle.headingSmall.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 8),
                ...widget.hasil.jadwal
                    // Batasi contoh agar halaman pratinjau tetap ringkas.
                    .take(8)
                    // Tampilkan setiap contoh dalam kartu jadwal.
                    .map((jadwal) => _PreviewScheduleCard(jadwal: jadwal)),
                // Beri tahu jika jumlah jadwal melebihi contoh yang ditampilkan.
                if (widget.hasil.jadwal.length > 8)
                  Padding(
                    // Jarakkan keterangan jumlah jadwal dari kartu contoh.
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Menampilkan 8 dari ${widget.hasil.jadwal.length} jadwal.',
                      style: AppTextStyle.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Sediakan tombol batal dan konfirmasi di bagian bawah halaman.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    // Nonaktifkan pembatalan saat impor sedang berjalan.
                    onPressed: _isImporting
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    // Cegah impor berulang selama proses berjalan.
                    onPressed: _isImporting ? null : _konfirmasiImpor,
                    // Tampilkan indikator proses atau ikon impor.
                    icon: _isImporting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file_outlined),
                    // Ubah label sesuai status impor.
                    label: Text(_isImporting ? 'Mengimpor...' : 'Ganti jadwal'),
                  ),
                ),
              ],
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

// Kartu yang menampilkan identitas file dan lembar kerja yang akan diimpor.
class _FileCard extends StatelessWidget {
  // Nama file yang dipilih.
  final String fileName;
  // Nama lembar kerja di dalam file.
  final String sheetName;

  // Membuat kartu identitas file.
  const _FileCard({required this.fileName, required this.sheetName});

  @override
  // Tampilkan ikon, nama file, dan nama lembar kerja.
  Widget build(BuildContext context) => Container(
    // Atur ruang isi serta bentuk kartu file.
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        // Ikon untuk menandai file dokumen.
        const Icon(
          Icons.description_outlined,
          color: AppColors.primary,
          size: 30,
        ),
        const SizedBox(width: 12),
        // Tampilkan rincian file dalam satu kolom.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                // Batasi nama file menjadi dua baris agar kartu tetap ringkas.
                fileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.headingSmall.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                // Tampilkan nama lembar kerja yang dibaca.
                'Lembar: $sheetName',
                style: AppTextStyle.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// Kartu ringkasan dengan angka, keterangan, ikon, dan warna.
class _SummaryCard extends StatelessWidget {
  // Nilai ringkasan yang ditampilkan.
  final String value;
  // Keterangan dari nilai ringkasan.
  final String label;
  // Ikon yang menggambarkan ringkasan.
  final IconData icon;
  // Warna ikon dan aksen ringkasan.
  final Color color;

  // Membuat ringkasan menggunakan data yang diberikan.
  const _SummaryCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  // Tampilkan ikon dan teks ringkasan dalam kartu.
  Widget build(BuildContext context) => Container(
    // Gunakan latar putih dan ruang dalam yang seimbang.
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        // Tampilkan ikon dengan warna yang diteruskan.
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                // Angka utama pada kartu ringkasan.
                value,
                style: AppTextStyle.headingSmall.copyWith(fontSize: 18),
              ),
              // Keterangan untuk angka utama.
              Text(label, style: AppTextStyle.bodySmall.copyWith(fontSize: 11)),
            ],
          ),
        ),
      ],
    ),
  );
}

// Baris untuk menampilkan satu catatan hasil pemeriksaan file.
class _NoteTile extends StatelessWidget {
  // Isi catatan yang perlu ditinjau.
  final String text;

  // Membuat baris catatan dari teks yang diberikan.
  const _NoteTile({required this.text});

  @override
  // Tampilkan ikon peringatan dan teks catatan.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ikon informasi untuk menandai catatan.
        const Icon(Icons.info_outline, size: 16, color: AppColors.warning),
        const SizedBox(width: 8),
        // Biarkan teks menggunakan sisa lebar yang tersedia.
        Expanded(child: Text(text, style: AppTextStyle.bodySmall)),
      ],
    ),
  );
}

// Kartu contoh jadwal yang berhasil dibaca dari file.
class _PreviewScheduleCard extends StatelessWidget {
  // Data jadwal yang akan ditampilkan.
  final JadwalPelajaran jadwal;

  // Membuat kartu pratinjau dari satu jadwal.
  const _PreviewScheduleCard({required this.jadwal});

  @override
  // Tampilkan hari, waktu, mata pelajaran, guru, dan kelas jika tersedia.
  Widget build(BuildContext context) => Container(
    // Pisahkan kartu contoh dan beri ruang di sekeliling isinya.
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        // Tampilkan hari dan rentang waktu pada kolom tetap.
        SizedBox(
          width: 76,
          child: Text(
            '${jadwal.hari.label}\n${jadwal.tampilanWaktu}',
            style: AppTextStyle.bodySmall.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 10),
        // Tampilkan informasi pelajaran dan pengajarnya.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                // Nama mata pelajaran pada jadwal.
                jadwal.mataPelajaran,
                style: AppTextStyle.headingSmall.copyWith(fontSize: 14),
              ),
              Text(
                // Gabungkan kelas jika ada dengan nama guru.
                [
                  if (jadwal.kelas != null) 'Kelas ${jadwal.kelas}',
                  jadwal.guru,
                ].join(' · '),
                style: AppTextStyle.bodySmall.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
