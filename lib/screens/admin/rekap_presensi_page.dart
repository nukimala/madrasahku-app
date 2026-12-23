import 'package:flutter/material.dart'; // Komponen dasar UI Flutter.

import '../../services/guru_service.dart'; // Dipakai untuk mengambil daftar mata pelajaran dari server.
import '../../services/presensi_pdf_service.dart'; // Layanan pembuat dan pencetak laporan rekap presensi PDF.
import '../../services/presensi_service.dart'; // Layanan pengambil data rekap presensi dari API & cache lokal.
import '../../services/siswa_service.dart'; // Dipakai untuk mengambil daftar kelas dari server.
import '../../utilis/app_colors.dart'; // Palet warna standar aplikasi.
import '../../utilis/app_text_style.dart'; // Gaya teks standar aplikasi.

/// Halaman Rekap Presensi (Role Admin) untuk memfilter, merekapitulasi, dan mengekspor laporan presensi ke PDF.
class RekapPresensiPage extends StatefulWidget {
  const RekapPresensiPage({super.key});

  @override
  State<RekapPresensiPage> createState() => _RekapPresensiPageState();
}

/// Mengelola filter waktu (semua/minggu/rentang/per bulan), filter mapel & kelas, data rekap dari API, dan ekspor PDF.
class _RekapPresensiPageState extends State<RekapPresensiPage> {
  // Konstanta nilai filter waktu: 'semua', 'minggu', 'rentang', atau format bulan 'yyyy-MM'.
  static const String _semua = 'semua';
  static const String _minggu = 'minggu';
  static const String _rentang = 'rentang';

  // Nama bulan bahasa Indonesia untuk mengubah key 'yyyy-MM' menjadi label yang mudah dibaca.
  static const List<String> _namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  // Daftar opsi filter mapel & kelas yang dimuat secara dinamis dari API.
  List<String> _mataPelajaran = ['Semua Mapel'];
  List<String> _daftarKelas = ['Semua Kelas'];

  // Nilai filter yang sedang dipilih di form (belum tentu diterapkan sebelum tombol Tampilkan ditekan).
  String _selectedFilter = _semua;
  String _selectedMapel = 'Semua Mapel';
  String _selectedKelas = 'Semua Kelas';
  late DateTime _dari;
  late DateTime _sampai;

  // Nilai filter yang sudah aktif diterapkan untuk menyaring data dan judul laporan PDF.
  String _appliedFilter = _semua;
  String _appliedMapel = 'Semua Mapel';
  String _appliedKelas = 'Semua Kelas';
  late DateTime _appliedDari;
  late DateTime _appliedSampai;

  // Daftar mentah catatan presensi harian yang sudah digabung dari API dan cache lokal.
  List<_CatatanPresensi> _catatan = [];
  // Daftar 12 bulan terakhir (format 'yyyy-MM') yang ditampilkan pada dialog pilih filter waktu.
  late final List<String> _opsiBulan;

  // Menandakan proses pengambilan rekap dari backend sedang berlangsung.
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    // Inisialisasi rentang tanggal default (7 hari terakhir sampai hari ini).
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _dari = today.subtract(const Duration(days: 7));
    _sampai = today;
    _appliedDari = _dari;
    _appliedSampai = _sampai;

    // Generate daftar 12 bulan terakhir secara realtime, dimulai dari bulan dan tahun saat ini.
    _opsiBulan = List.generate(12, (i) {
      final d = DateTime(today.year, today.month - i, 1);
      return _bulanKey(d);
    });

    // Muat pilihan filter (mapel & kelas) serta data rekap presensi dari server saat halaman dibuka.
    _muatFilterMaster();
    _muatDataApi();
  }

  /// Memuat opsi filter Mata Pelajaran dan Kelas secara paralel menggunakan [Future.wait].
  Future<void> _muatFilterMaster() async {
    try {
      final futures = await Future.wait([
        GuruService().fetchMapel(),
        SiswaService().fetchKelas(),
      ]);

      if (!mounted) return;

      final mapelList = futures[0] as List<String>;
      final kelasList = futures[1] as List<KelasOption>;

      setState(() {
        if (mapelList.isNotEmpty) {
          _mataPelajaran = ['Semua Mapel', ...mapelList.toSet()];
        }
        if (kelasList.isNotEmpty) {
          // Normalisasi penulisan agar selalu diawali kata "Kelas " tanpa duplikasi.
          final formattedKelas = kelasList.map((k) {
            final name = k.name.trim();
            return name.toLowerCase().startsWith('kelas') ? name : 'Kelas $name';
          }).toSet().toList();
          _daftarKelas = ['Semua Kelas', ...formattedKelas];
        }

        // Reset pilihan ke default jika nilai sebelumnya tidak lagi tersedia di server.
        if (!_mataPelajaran.contains(_selectedMapel)) {
          _selectedMapel = 'Semua Mapel';
        }
        if (!_daftarKelas.contains(_selectedKelas)) {
          _selectedKelas = 'Semua Kelas';
        }
      });
    } catch (_) {}
  }

  /// Mengambil data rekap presensi dari endpoint /attendance/recap dan menggabungkannya dengan cache lokal.
  Future<void> _muatDataApi() async {
    setState(() {
      _isLoading = true;
    });

    try {
      DateTime? startDate;
      DateTime? endDate;
      String? monthFilter;

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // Tentukan parameter query tanggal atau bulan sesuai filter yang sedang diterapkan.
      if (_appliedFilter == _minggu) {
        startDate = today.subtract(const Duration(days: 7));
        endDate = today;
      } else if (_appliedFilter == _rentang) {
        startDate = _appliedDari;
        endDate = _appliedSampai;
      } else if (_appliedFilter != _semua) {
        monthFilter = _appliedFilter; // format 'yyyy-MM'
      }

      final records = await PresensiService.instance.ambilRekapAdminApi(
        month: monthFilter,
        startDate: startDate,
        endDate: endDate,
        mapel: _appliedMapel,
        kelas: _appliedKelas,
      );

      if (!mounted) return;

      // Gabungkan data dari server dengan catatan lokal (jika ada presensi baru di perangkat).
      final localRecords = PresensiService.instance.ambilRekapLokal();
      final List<_CatatanPresensi> list = [];
      // Set kunci unik (nama|tanggal) untuk mencegah data ganda antara API dan cache lokal.
      final recordKeys = <String>{};

      for (final item in [...records, ...localRecords]) {
        if (item is! Map) continue;

        final dStr =
            item['attendance_date'] ?? item['tanggal'] ?? item['date'];
        final tgl = dStr != null ? DateTime.tryParse(dStr.toString()) : null;
        if (tgl == null) continue;

        final guruName =
            (item['teacher_name'] ?? item['nama'] ?? 'Guru').toString();
        final key =
            '${guruName.trim().toLowerCase()}|${tgl.year}-${tgl.month}-${tgl.day}';
        if (!recordKeys.add(key)) continue;

        final rowMapel =
            (item['mapel'] ?? item['subject_name'] ?? 'Umum').toString();
        final rowKelas =
            (item['kelas'] ?? item['class_name'] ?? 'Semua Kelas').toString();
        // Dianggap tercatat pulang jika flag pulang == true atau kolom check_out_at terisi.
        final isPulang = item['pulang'] == true || item['check_out_at'] != null;

        list.add(_CatatanPresensi(
          nama: guruName,
          mapel: rowMapel,
          kelas: rowKelas,
          tanggal: tgl,
          pulang: isPulang,
        ));
      }

      setState(() {
        _catatan = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      // Fallback: jika API gagal/offline, tetap tampilkan data dari cache lokal.
      setState(() {
        _catatan = PresensiService.instance.ambilRekapLokal().map((item) {
          final tanggal = DateTime.parse(item['attendance_date'] as String);
          return _CatatanPresensi(
            nama: item['teacher_name'] as String,
            mapel: item['mapel'] as String,
            kelas: item['kelas'] as String,
            tanggal: tanggal,
            pulang: item['check_out_at'] != null,
          );
        }).toList();
        _isLoading = false;
      });
    }
  }

  /// Mengubah [DateTime] menjadi kunci string format 'yyyy-MM' (contoh: '2026-12').
  String _bulanKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  /// Mengubah kunci 'yyyy-MM' menjadi label bulan berbahasa Indonesia (contoh: 'Desember 2026').
  String _labelBulan(String key) {
    final parts = key.split('-');
    final tahun = parts[0];
    final bulan = int.parse(parts[1]);
    return '${_namaBulan[bulan - 1]} $tahun';
  }

  /// Mengembalikan teks tampilan yang sesuai untuk nilai filter waktu yang dipilih.
  String _labelFilter(String value) {
    switch (value) {
      case _semua:
        return 'Semua Bulan';
      case _minggu:
        return 'Seminggu Lalu';
      case _rentang:
        return 'Pilih Rentang Waktu';
      default:
        return _labelBulan(value);
    }
  }

  /// Memformat [DateTime] menjadi string 'dd/MM/yyyy' untuk ditampilkan pada pemilih rentang tanggal.
  String _formatTanggal(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  /// Memeriksa apakah [tanggal] catatan memenuhi kriteria filter waktu yang diterapkan.
  bool _lolosFilterWaktu(DateTime tanggal) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (_appliedFilter) {
      case _semua:
        return true;
      case _minggu:
        return !tanggal.isBefore(today.subtract(const Duration(days: 7))) &&
            !tanggal.isAfter(today);
      case _rentang:
        return !tanggal.isBefore(_appliedDari) &&
            !tanggal.isAfter(_appliedSampai);
      default:
        return _bulanKey(tanggal) == _appliedFilter;
    }
  }

  /// Mencocokkan mata pelajaran item terhadap filter mapel aktif.
  bool _matchMapel(String itemMapel, String filterMapel) {
    if (filterMapel == 'Semua Mapel') return true;
    return itemMapel.trim().toLowerCase() == filterMapel.trim().toLowerCase();
  }

  /// Mencocokkan kelas item terhadap filter kelas aktif (mengabaikan awalan kata "Kelas ").
  bool _matchKelas(String itemKelas, String filterKelas) {
    if (filterKelas == 'Semua Kelas') return true;
    final f = filterKelas.replaceFirst(RegExp(r'^Kelas\s+', caseSensitive: false), '').trim().toLowerCase();
    final i = itemKelas.replaceFirst(RegExp(r'^Kelas\s+', caseSensitive: false), '').trim().toLowerCase();
    return f == i || itemKelas.toLowerCase().contains(f);
  }

  /// Mengelompokkan dan menjumlahkan jumlah Hadir dan Pulang per nama dari catatan yang lolos filter.
  List<_RekapSiswa> _hitungRekap() {
    final data = _catatan.where((c) {
      return _matchMapel(c.mapel, _appliedMapel) &&
          _matchKelas(c.kelas, _appliedKelas) &&
          _lolosFilterWaktu(c.tanggal);
    });

    final Map<String, _RekapSiswa> hasil = {};
    for (final c in data) {
      final rekap = hasil.putIfAbsent(c.nama, () => _RekapSiswa(c.nama, c.mapel, c.kelas));
      if (c.pulang) {
        rekap.pulang++;
      } else {
        rekap.hadir++;
      }
    }

    return hasil.values.toList();
  }

  /// Menerapkan filter yang dipilih pengguna lalu mengambil ulang data rekap dari backend.
  void _tampilkanRekap() {
    FocusScope.of(context).unfocus();

    setState(() {
      _appliedFilter = _selectedFilter;
      _appliedMapel = _selectedMapel;
      _appliedKelas = _selectedKelas;
      _appliedDari = _dari;
      _appliedSampai = _sampai;
    });

    _muatDataApi();
  }

  /// Membuka dialog pilihan filter waktu (Semua Bulan, Seminggu Lalu, Rentang Waktu, atau 12 bulan terakhir).
  Future<void> _bukaDialogFilter() async {
    final hasil = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.25),
      builder: (context) {
        return _FilterDialog(
          selected: _selectedFilter,
          opsiBulan: _opsiBulan,
          labelBulan: _labelBulan,
        );
      },
    );

    if (hasil != null) {
      setState(() {
        _selectedFilter = hasil;
      });
    }
  }

  /// Membuka DatePicker untuk memilih tanggal awal ([isDari] = true) atau tanggal akhir ([isDari] = false).
  Future<void> _pilihTanggal({required bool isDari}) async {
    final initial = isDari ? _dari : _sampai;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked == null) return;

    // Jaga agar tanggal "Dari" tidak pernah lebih besar daripada tanggal "Sampai".
    setState(() {
      if (isDari) {
        _dari = picked;
        if (_sampai.isBefore(_dari)) _sampai = _dari;
      } else {
        _sampai = picked;
        if (_dari.isAfter(_sampai)) _dari = _sampai;
      }
    });
  }

  /// Mengubah hasil rekapitulasi yang sedang tampil menjadi dokumen PDF dan membuka pratinjau cetak/unduh.
  Future<void> _exportPdf() async {
    final rekap = _hitungRekap();
    if (rekap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada data presensi untuk diekspor ke PDF'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menyiapkan dokumen PDF...'),
          duration: Duration(seconds: 1),
        ),
      );

      final items = rekap.map((r) => RekapItemPdf(
        nama: r.nama,
        mapel: r.mapel,
        kelas: r.kelas,
        hadir: r.hadir,
        pulang: r.pulang,
      )).toList();

      await PresensiPdfService.exportPdf(
        periode: _labelFilter(_appliedFilter),
        mapel: _appliedMapel,
        kelas: _appliedKelas,
        items: items,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengekspor PDF: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rekap = _hitungRekap();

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
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Rekap Presensi',
                        style: AppTextStyle.headingSmall.copyWith(
                          fontSize: 19,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _exportPdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                      label: const Text('PDF'),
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

              // Form filter.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pilih filter', style: _labelStyle),
                    const SizedBox(height: 12),

                    // Dropdown filter waktu (membuka dialog).
                    InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: _bukaDialogFilter,
                      child: _InputSurface(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 34, right: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _labelFilter(_selectedFilter),
                                  style: _valueStyle,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 28,
                                color: Color(0xFF222222),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Dari - Sampai (hanya untuk rentang waktu).
                    if (_selectedFilter == _rentang) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _DateField(
                            label: 'Dari',
                            value: _formatTanggal(_dari),
                            onTap: () => _pilihTanggal(isDari: true),
                          ),
                          const SizedBox(width: 16),
                          _DateField(
                            label: 'Sampai',
                            value: _formatTanggal(_sampai),
                            onTap: () => _pilihTanggal(isDari: false),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16),

                    Text('Pilih Mapel', style: _labelStyle),
                    const SizedBox(height: 12),

                    _InputSurface(
                      child: _buildDropdown(
                        value: _selectedMapel,
                        items: _mataPelajaran,
                        onChanged: (v) => setState(() => _selectedMapel = v),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text('Pilih Kelas', style: _labelStyle),
                    const SizedBox(height: 12),

                    _InputSurface(
                      child: _buildDropdown(
                        value: _selectedKelas,
                        items: _daftarKelas,
                        onChanged: (v) => setState(() => _selectedKelas = v),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Tombol tampilkan.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _tampilkanRekap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 5,
                      shadowColor: Colors.black.withOpacity(0.20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(21),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 2.5),
                          )
                        : Text(
                            'Tampilkan',
                            style: AppTextStyle.button.copyWith(fontSize: 16),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Judul daftar presensi & info filter aktif.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daftar Presensi',
                    style: AppTextStyle.headingSmall.copyWith(
                      color: Colors.black,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    '${rekap.length} Data',
                    style: AppTextStyle.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Daftar presensi siswa / guru.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 20, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.10),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : rekap.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'Data presensi tidak ditemukan untuk filter ini.',
                                textAlign: TextAlign.center,
                                style: AppTextStyle.bodyLarge.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int i = 0; i < rekap.length; i++) ...[
                                _PresensiRow(data: rekap[i]),
                                if (i != rekap.length - 1)
                                  const Divider(height: 24, thickness: 0.8, color: Color(0xFFEEEEEE)),
                              ],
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

  /// Helper widget dropdown untuk pilihan Mata Pelajaran dan Kelas pada form filter.
  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    // Pastikan value selalu ada di dalam daftar items agar DropdownButton tidak melempar assertion error.
    final validValue = items.contains(value) ? value : items.first;

    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: validValue,
        isExpanded: true,
        dropdownColor: AppColors.white,
        icon: const Padding(
          padding: EdgeInsets.only(right: 16),
          child: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 28,
            color: Color(0xFF222222),
          ),
        ),
        padding: const EdgeInsets.only(left: 34),
        borderRadius: BorderRadius.circular(14),
        style: _valueStyle,
        items: items
            .map((e) => DropdownMenuItem<String>(value: e, child: Text(e)))
            .toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  TextStyle get _labelStyle => AppTextStyle.headingSmall.copyWith(
        color: Colors.black,
        fontSize: 15,
      );

  TextStyle get _valueStyle => AppTextStyle.bodyLarge.copyWith(
        color: const Color(0xFF222222),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      );
}

/// Dialog popup berisi daftar opsi filter waktu (Semua Bulan, Seminggu Lalu, Rentang Waktu, dan 12 bulan terakhir).
class _FilterDialog extends StatelessWidget {
  final String selected;
  final List<String> opsiBulan;
  final String Function(String) labelBulan;

  const _FilterDialog({
    required this.selected,
    required this.opsiBulan,
    required this.labelBulan,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 4),
          children: [
            _opsi(context, 'Semua Bulan', 'semua'),
            _opsi(context, 'Seminggu Lalu', 'minggu'),
            _opsi(
              context,
              'Pilih Rentang Waktu',
              'rentang',
              icon: Icons.access_time,
            ),
            for (final key in opsiBulan) _opsi(context, labelBulan(key), key),
          ],
        ),
      ),
    );
  }

  /// Satu baris opsi radio di dalam dialog filter waktu; mengembalikan [value] saat ditekan.
  Widget _opsi(
    BuildContext context,
    String label,
    String value, {
    IconData? icon,
  }) {
    final isSelected = selected == value;

    return InkWell(
      onTap: () => Navigator.pop(context, value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Color(0xFFE3E3E3), width: 1),
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: Colors.black),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                label,
                style: AppTextStyle.bodyLarge.copyWith(
                  color: Colors.black,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 22,
              color: isSelected ? AppColors.primary : Colors.black,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol pemilih tanggal ringkas untuk rentang "Dari" dan "Sampai".
class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyle.bodyLarge.copyWith(
            color: Colors.black,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            width: 112,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: AppTextStyle.bodyLarge.copyWith(
                      color: const Color(0xFF222222),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: Color(0xFF222222),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Kontainer input putih bersudut membulat dengan bayangan halus untuk seluruh dropdown filter.
class _InputSurface extends StatelessWidget {
  final Widget child;

  const _InputSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 47,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Baris tampilan hasil rekapitulasi per guru/siswa (nama, badge kelas, mapel, serta badge Hadir & Pulang).
class _PresensiRow extends StatelessWidget {
  final _RekapSiswa data;

  const _PresensiRow({required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                data.nama,
                style: AppTextStyle.headingSmall.copyWith(
                  color: Colors.black,
                  fontSize: 15,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                data.kelas,
                style: AppTextStyle.bodySmall.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          'Mapel: ${data.mapel}',
          style: AppTextStyle.bodySmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Wrap(
            spacing: 24,
            runSpacing: 6,
            children: [
              _statusBadge('Hadir', data.hadir, AppColors.primary, const Color(0xFFE8F5E9)),
              _statusBadge('Pulang', data.pulang, const Color(0xFF1E88E5), const Color(0xFFE3F2FD)),
            ],
          ),
        ),
      ],
    );
  }

  /// Badge berwarna untuk menampilkan jumlah hitungan Hadir (hijau) atau Pulang (biru).
  Widget _statusBadge(String label, int count, Color color, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $count',
        style: AppTextStyle.bodySmall.copyWith(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Model internal untuk menyimpan satu catatan presensi harian mentah sebelum direkap.
class _CatatanPresensi {
  final String nama;
  final String mapel;
  final String kelas;
  final DateTime tanggal;
  final bool pulang;

  const _CatatanPresensi({
    required this.nama,
    required this.mapel,
    required this.kelas,
    required this.tanggal,
    required this.pulang,
  });
}

/// Model internal hasil akumulasi jumlah kehadiran (hadir) dan kepulangan (pulang) per nama.
class _RekapSiswa {
  final String nama;
  final String mapel;
  final String kelas;
  int hadir = 0;
  int pulang = 0;

  _RekapSiswa(this.nama, this.mapel, this.kelas);
}
