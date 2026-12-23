import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter.

import '../../../models/jadwal_model.dart'; // Memakai model jadwal, hari, dan semester.
import '../../../services/guru_service.dart'; // Memuat daftar guru untuk pilihan formulir.
import '../../../services/jadwal_service.dart'; // Menyimpan jadwal dan menyediakan data bawaan.
import '../../../services/master_data_service.dart'; // Memuat kelas dan mata pelajaran.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.

// Halaman formulir untuk menambah atau mengubah jadwal pelajaran.
class TambahJadwalPage extends StatefulWidget {
  // Tahun ajaran untuk jadwal yang sedang dibuat atau diubah.
  final String tahunAjaran;
  // Semester untuk jadwal yang sedang dibuat atau diubah.
  final Semester semester;
  // Kelas awal yang dipilih, jika formulir dibuka dari filter kelas.
  final String? kelas;
  // Hari awal yang dipilih pada formulir.
  final HariSekolah hari;
  // Jadwal yang akan diubah; null berarti membuat jadwal baru.
  final JadwalPelajaran? jadwal;

  // Membuat formulir dengan periode, pilihan awal, dan jadwal opsional.
  const TambahJadwalPage({
    super.key,
    required this.tahunAjaran,
    required this.semester,
    required this.kelas,
    required this.hari,
    this.jadwal,
  });

  // Membuat state untuk mengelola isian dan proses penyimpanan.
  @override
  State<TambahJadwalPage> createState() => _TambahJadwalPageState();
}

class _TambahJadwalPageState extends State<TambahJadwalPage> {
  // Kunci untuk menjalankan validasi pada formulir.
  final _formKey = GlobalKey<FormState>();
  // Hari yang dipilih untuk jadwal.
  late HariSekolah _hari;
  // Waktu mulai dalam jumlah menit sejak tengah malam.
  late int _mulaiMenit;
  // Waktu selesai dalam jumlah menit sejak tengah malam.
  late int _selesaiMenit;
  // Menentukan apakah jadwal terikat pada kelas tertentu.
  late bool _hasClass;
  // Kelas yang dipilih.
  String? _kelas;
  // Mata pelajaran yang dipilih.
  String? _mapel;
  // Guru yang dipilih.
  String? _guru;
  // Ruang yang dipilih atau dikosongkan.
  String? _ruang;
  // Menandakan bahwa penyimpanan sedang berlangsung.
  bool _isSaving = false;

  // Daftar kelas dan ruang untuk dropdown.
  // Awalnya diisi data bawaan (fallback) agar langsung siap saat render pertama,
  // lalu diperbarui dari database melalui MasterDataService.
  // Setiap daftar juga mempertahankan pilihan lama jika data server berubah.
  late List<String> _daftarKelas;
  late List<String> _daftarRuang;
  late List<String> _daftarMapel;
  late List<String> _daftarGuru;

  // Menentukan mode ubah berdasarkan ketersediaan jadwal awal.
  bool get _isEditing => widget.jadwal != null;

  @override
  void initState() {
    // Jalankan inisialisasi bawaan State.
    super.initState();
    // Ambil jadwal awal jika halaman digunakan untuk mengubah data.
    final jadwal = widget.jadwal;
    // Isi nilai awal dari jadwal lama atau parameter halaman.
    _hari = jadwal?.hari ?? widget.hari;
    // Gunakan waktu awal bawaan jika jadwal baru.
    _mulaiMenit = jadwal?.mulaiMenit ?? 7 * 60;
    _selesaiMenit = jadwal?.selesaiMenit ?? 7 * 60 + 40;
    // Gunakan kelas dari jadwal lama atau kelas filter yang diteruskan.
    _kelas = jadwal?.kelas ?? widget.kelas;
    // Jadwal terkait kelas jika nilai kelas tersedia.
    _hasClass = _kelas != null;
    // Isi mata pelajaran dan guru dari jadwal lama jika ada.
    _mapel = jadwal?.mataPelajaran;
    _guru = jadwal?.guru;
    // Saat tambah jadwal baru dengan kelas terpilih, isi ruang otomatis sesuai kelasnya.
    _ruang =
        jadwal?.ruang ??
        (_hasClass && _kelas != null ? 'Ruang Kelas $_kelas' : null);

    _daftarKelas = {...JadwalService.daftarKelas, ?_kelas}.toList();
    _daftarRuang = {...JadwalService.daftarRuang, ?_ruang}.toList();
    _daftarMapel = {...JadwalService.daftarMapel, ?_mapel}.toList();
    _daftarGuru = {...JadwalService.daftarGuru, ?_guru}.toList();
    // Perbarui pilihan awal dengan data terbaru dari server.
    _loadMasterData();
  }

  /// Mengambil daftar kelas, ruang, mapel, dan guru terbaru dari API/database
  /// agar semua dropdown di form jadwal selalu sinkron dengan server.
  Future<void> _loadMasterData() async {
    try {
      // Muat kelas, mata pelajaran, dan guru secara bersamaan.
      final results = await Future.wait<List<dynamic>>([
        // Ambil kelas; gunakan daftar kosong jika layanan kelas gagal.
        () async {
          try {
            return await MasterDataService.instance.fetchKelas();
          } catch (_) {
            return const <dynamic>[];
          }
        }(),
        // Ambil mata pelajaran; gunakan daftar kosong jika layanan mapel gagal.
        () async {
          try {
            return await MasterDataService.instance.fetchMapel();
          } catch (_) {
            return const <dynamic>[];
          }
        }(),
        // Ambil guru; gunakan daftar kosong jika layanan guru gagal.
        () async {
          try {
            return await GuruService().fetchAll();
          } catch (_) {
            return const <dynamic>[];
          }
        }(),
      ]);
      // Jangan memperbarui state jika halaman sudah ditutup.
      if (!mounted) return;

      // Pisahkan hasil pemuatan sesuai urutan permintaan.
      final kelasList = results[0];
      final mapelList = results[1];
      final guruList = results[2];

      setState(() {
        if (kelasList.isNotEmpty) {
          // Ambil nama kelas yang tidak kosong dan hilangkan duplikat.
          final kelasNames = kelasList
              .map((k) => k.nama.toString().trim())
              .where((nama) => nama.isNotEmpty)
              .toSet();
          // Bentuk nama ruang dari nama kelas yang tersedia.
          final ruangNames = kelasNames
              .map(
                (nama) => nama.startsWith('Kelas ')
                    ? 'Ruang $nama'
                    : 'Ruang Kelas $nama',
              )
              .toSet();
          // Perbarui daftar kelas dan ruang, sambil mempertahankan nilai terpilih.
          _daftarKelas = <String>{...kelasNames, ?_kelas}.toList();
          _daftarRuang = <String>{...ruangNames, ?_ruang}.toList();
        }
        if (mapelList.isNotEmpty) {
          // Ambil nama mata pelajaran yang tidak kosong dan hilangkan duplikat.
          final mapelNames = mapelList
              .map((m) => m.nama.toString().trim())
              .where((nama) => nama.isNotEmpty)
              .toSet();
          // Perbarui daftar mapel tanpa menghilangkan pilihan lama.
          _daftarMapel = <String>{...mapelNames, ?_mapel}.toList();
        }
        if (guruList.isNotEmpty) {
          // Ambil nama guru yang tidak kosong dan hilangkan duplikat.
          final guruNames = guruList
              .map((g) => g.nama.toString().trim())
              .where((nama) => nama.isNotEmpty)
              .toSet();
          // Perbarui daftar guru tanpa menghilangkan pilihan lama.
          _daftarGuru = <String>{...guruNames, ?_guru}.toList();
        }
      });
    } catch (_) {
      // Jika offline / gagal memuat dari API, tetap gunakan data fallback awal.
    }
  }

  Future<void> _pilihWaktu({required bool waktuMulai}) async {
    // Tentukan waktu awal berdasarkan kolom mulai atau selesai yang dipilih.
    final menitSaatIni = waktuMulai ? _mulaiMenit : _selesaiMenit;
    // Buka pemilih waktu dengan tampilan yang disesuaikan tema aplikasi.
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: menitSaatIni ~/ 60,
        minute: menitSaatIni % 60,
      ),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: AppColors.primary,
            surface: AppColors.white,
            onSurface: AppColors.textPrimary,
          ),
          timePickerTheme: TimePickerThemeData(
            backgroundColor: AppColors.white,
            dialBackgroundColor: const Color(0xFFF9FAFB),
            dialHandColor: AppColors.primary,
            dialTextColor: AppColors.textPrimary,
            hourMinuteColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.primaryLight
                  : const Color(0xFFF3F4F6),
            ),
            hourMinuteTextColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.primaryDark
                  : AppColors.textPrimary,
            ),
            dayPeriodColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.primaryLight
                  : AppColors.white,
            ),
            dayPeriodTextColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.primaryDark
                  : AppColors.textSecondary,
            ),
            dayPeriodBorderSide: const BorderSide(color: AppColors.border),
          ),
        ),
        child: child!,
      ),
    );
    // Abaikan jika pemilih dibatalkan atau halaman sudah tidak aktif.
    if (picked == null || !mounted) return;

    setState(() {
      // Ubah jam dan menit pilihan menjadi jumlah menit sejak tengah malam.
      final menit = picked.hour * 60 + picked.minute;
      // Perbarui kolom waktu yang sedang dipilih.
      if (waktuMulai) {
        _mulaiMenit = menit;
      } else {
        _selesaiMenit = menit;
      }
    });
  }

  Future<void> _simpan() async {
    // Hentikan penyimpanan jika ada input wajib yang belum valid.
    if (!_formKey.currentState!.validate()) return;

    // Susun model jadwal dari pilihan periode dan isian formulir.
    final jadwal = JadwalPelajaran(
      id: widget.jadwal?.id ?? 0,
      tahunAjaran: widget.tahunAjaran,
      semester: widget.semester,
      kelas: _hasClass ? _kelas : null,
      hari: _hari,
      mulaiMenit: _mulaiMenit,
      selesaiMenit: _selesaiMenit,
      mataPelajaran: _mapel!,
      guru: _guru!,
      ruang: _ruang,
    );
    // Tampilkan indikator agar pengguna tidak mengirim berulang kali.
    setState(() => _isSaving = true);
    try {
      // Simpan jadwal dan kecualikan ID lama saat memeriksa bentrokan edit.
      final error = await JadwalService.instance.simpan(
        jadwal,
        kecualiId: widget.jadwal?.id,
      );
      // Jangan mengakses UI jika halaman sudah ditutup.
      if (!mounted) return;
      if (error != null) {
        // Hentikan indikator dan tampilkan alasan jadwal tidak dapat disimpan.
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        return;
      }

      // Tutup formulir dengan hasil berhasil agar halaman sebelumnya diperbarui.
      Navigator.pop(context, true);
    } catch (error) {
      // Jangan menampilkan pesan jika halaman sudah tidak aktif.
      if (!mounted) return;
      // Hentikan indikator dan tampilkan kegagalan dari layanan.
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Jadwal gagal disimpan: $error')));
    }
  }

  @override
  // Bangun formulir jadwal dengan periode dan tombol simpan.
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
                    _isEditing ? 'Ubah Jadwal' : 'Tambah Jadwal',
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
          // Gunakan ruang utama untuk formulir yang dapat digulir.
          Expanded(
            // Izinkan pengguna menggulir formulir pada layar pendek.
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              // Hubungkan semua isian ke validator formulir.
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tampilkan tahun ajaran dan semester yang sedang diatur.
                    _PeriodeBanner(
                      tahunAjaran: widget.tahunAjaran,
                      semesterLabel: widget.semester.label,
                    ),
                    const SizedBox(height: 16),
                    // Bungkus sakelar pengaturan kelas dengan dekorasi input.
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                        boxShadow: _fieldShadow,
                      ),
                      child: SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        activeThumbColor: AppColors.white,
                        activeTrackColor: AppColors.primary,
                        inactiveThumbColor: AppColors.textSecondary,
                        inactiveTrackColor: AppColors.border,
                        // Jelaskan bahwa jadwal boleh berlaku untuk kelas tertentu.
                        title: Text(
                          'Jadwal untuk kelas tertentu',
                          style: AppTextStyle.bodyLarge.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        // Terangkan bahwa kelas tidak wajib diisi.
                        subtitle: Text(
                          'Kelas boleh dikosongkan',
                          style: AppTextStyle.bodyMedium.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        // Tampilkan status keterikatan kelas saat ini.
                        value: _hasClass,
                        // Perbarui apakah jadwal menggunakan kelas tertentu.
                        onChanged: (value) => setState(() => _hasClass = value),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_hasClass) ...[
                      // Tampilkan input kelas hanya jika sakelar kelas aktif.
                      const _FieldLabel('Kelas'),
                      _DropdownField<String>(
                        hint: 'Pilih kelas',
                        value: _kelas,
                        items: _daftarKelas,
                        label: (item) => item,
                        onChanged: (value) => setState(() {
                          // Simpan kelas yang baru dipilih.
                          _kelas = value;
                          // Sinkronkan ruang otomatis saat kelas diganti, selama belum
                          // diubah ke ruang non-kelas secara manual.
                          if (value != null &&
                              (_ruang == null ||
                                  _ruang!.startsWith('Ruang Kelas '))) {
                            _ruang = 'Ruang Kelas $value';
                          }
                        }),
                        validator: (value) =>
                            value == null ? 'Pilih kelas' : null,
                      ),
                      const SizedBox(height: 18),
                    ],
                    // Pilih hari untuk jadwal.
                    const _FieldLabel('Hari'),
                    _DropdownField<HariSekolah>(
                      hint: 'Pilih hari',
                      value: _hari,
                      items: HariSekolah.values,
                      label: (hari) => hari.label,
                      onChanged: (value) => setState(() => _hari = value!),
                      validator: (_) => null,
                    ),
                    const SizedBox(height: 18),
                    // Pilih waktu mulai dan selesai.
                    const _FieldLabel('Waktu Pelajaran'),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeField(
                            // Pilih waktu mulai melalui pemilih waktu.
                            label: 'Mulai',
                            menit: _mulaiMenit,
                            onTap: () => _pilihWaktu(waktuMulai: true),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '—',
                            style: AppTextStyle.bodyLarge.copyWith(
                              fontSize: 16,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: _TimeField(
                            // Pilih waktu selesai melalui pemilih waktu.
                            label: 'Selesai',
                            menit: _selesaiMenit,
                            onTap: () => _pilihWaktu(waktuMulai: false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const _FieldLabel('Mata Pelajaran'),
                    // LOGIKA KHUSUS MODE EDIT MATA PELAJARAN:
                    // Sesuai kebutuhan, saat mengedit jadwal (misal: Nariyahan), mapel yang
                    // sedang diedit tersebut tidak boleh muncul di daftar pilihan dropdown.
                    //
                    // Masalah teknis di Flutter:
                    // `DropdownButtonFormField` mewajibkan `value` yang aktif ada di dalam `items`.
                    // Jika `Nariyahan` kita hapus dari `items` tapi `value` tetap `Nariyahan`,
                    // Flutter akan melempar error assertion.
                    //
                    // Solusinya:
                    // 1. Jika user belum memilih mapel baru (`mapelMasihAwal == true`),
                    //    kita kirim `value: null` ke dropdown, lalu tampilkan nama mapel awal
                    //    lewat `hint` dengan warna teks normal (`isHintAsValue: true`).
                    // 2. Saat user memilih mapel baru (misal: Matematika), `_mapel` berubah
                    //    jadi Matematika, sehingga `mapelMasihAwal` menjadi `false` dan
                    //    dropdown menampilkan `value: _mapel` seperti biasa.
                    Builder(
                      builder: (context) {
                        // Ambil nama mapel asli sebelum diedit (null jika sedang tambah jadwal baru).
                        final mapelAwal = widget.jadwal?.mataPelajaran;

                        // Bernilai true selama user sedang edit DAN belum mengganti mapel awal.
                        final mapelMasihAwal =
                            _isEditing && _mapel == mapelAwal;

                        // Susun daftar pilihan dropdown tanpa menyertakan `mapelAwal` saat mode edit.
                        final pilihanMapel = <String>{
                          ..._daftarMapel,
                          // Pastikan mapel baru yang dipilih user tetap ada di daftar jika belum termasuk.
                          if (!mapelMasihAwal && _mapel != null) _mapel!,
                        }.where((item) => !_isEditing || item != mapelAwal).toList();

                        return _DropdownField<String>(
                          // Jika mapel masih sama dengan mapel awal, tampilkan di `hint` agar
                          // kotak input tidak kosong meski `value`-nya bernilai null.
                          hint: mapelMasihAwal
                              ? mapelAwal!
                              : 'Pilih mata pelajaran',
                          isHintAsValue: mapelMasihAwal,
                          value: mapelMasihAwal ? null : _mapel,
                          items: pilihanMapel,
                          label: (item) => item,
                          onChanged: (value) => setState(() => _mapel = value),
                          // Validator mengecek variabel state `_mapel` (bukan parameter `value`
                          // milik FormField), supaya jika user langsung klik Simpan tanpa
                          // mengubah mapel awal, validasi tetap dianggap valid.
                          validator: (_) =>
                              _mapel == null ? 'Pilih mata pelajaran' : null,
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    // Pilih guru yang mengajar jadwal ini.
                    const _FieldLabel('Guru'),
                    _DropdownField<String>(
                      hint: 'Pilih guru',
                      value: _guru,
                      items: {..._daftarGuru, ?_guru}.toList(),
                      label: (item) => item,
                      onChanged: (value) => setState(() => _guru = value),
                      validator: (value) => value == null ? 'Pilih guru' : null,
                    ),
                    const SizedBox(height: 18),
                    // Ruang bersifat opsional dan dapat dikosongkan.
                    const _FieldLabel('Ruang (opsional)'),
                    _DropdownField<String>(
                      hint: 'Pilih ruang (opsional)',
                      value: _ruang,
                      items: {..._daftarRuang, ?_ruang}.toList(),
                      label: (item) => item,
                      onChanged: (value) => setState(() => _ruang = value),
                      validator: (_) => null,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      // Beri informasi bahwa jam dapat disesuaikan dengan hari sekolah.
                      'Jam pelajaran dapat disesuaikan untuk jadwal Senin–Kamis dan Jumat–Sabtu.',
                      style: AppTextStyle.bodySmall.copyWith(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Letakkan tombol penyimpanan di bagian bawah formulir.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                // Nonaktifkan tombol selama proses simpan berlangsung.
                onPressed: _isSaving ? null : _simpan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                // Tampilkan indikator saat menyimpan atau label tombol.
                child: _isSaving
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          color: AppColors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _isEditing ? 'Simpan Perubahan' : 'Simpan Jadwal',
                        style: AppTextStyle.button.copyWith(fontSize: 16),
                      ),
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

const _fieldShadow = [
  // Bayangan halus yang digunakan bersama oleh kontrol formulir.
  BoxShadow(
    color: AppColors.shadow,
    blurRadius: 6,
    offset: Offset(0, 1),
  ),
];

// Banner informasi periode jadwal yang sedang diatur.
class _PeriodeBanner extends StatelessWidget {
  // Tahun ajaran yang dipilih pada halaman sebelumnya.
  final String tahunAjaran;
  // Label semester yang dipilih.
  final String semesterLabel;

  // Membuat banner dari informasi periode.
  const _PeriodeBanner({
    required this.tahunAjaran,
    required this.semesterLabel,
  });

  @override
  // Tampilkan ikon kalender dan keterangan periode.
  Widget build(BuildContext context) => Container(
    // Bentangkan banner selebar area dan beri jarak di dalamnya.
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.primaryLight.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        // Ikon untuk menandai informasi periode kalender.
        const Icon(
          Icons.calendar_today_outlined,
          size: 16,
          color: AppColors.primaryDark,
        ),
        const SizedBox(width: 8),
        // Tampilkan tahun ajaran dan semester.
        Expanded(
          child: Text(
            'Periode · $tahunAjaran · Semester $semesterLabel',
            style: AppTextStyle.bodyMedium.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    ),
  );
}

// Label yang diletakkan di atas input formulir.
class _FieldLabel extends StatelessWidget {
  // Teks label yang akan ditampilkan.
  final String text;

  // Membuat label berdasarkan teks yang diberikan.
  const _FieldLabel(this.text);

  @override
  // Beri jarak dari input berikutnya dan gunakan gaya label aplikasi.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: AppTextStyle.label.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );
}

class _DropdownField<T> extends StatelessWidget {
  // Petunjuk yang tampil saat tidak ada nilai terpilih.
  final String hint;
  // Jika true, teks `hint` ditampilkan dengan warna teks aktif (bukan warna placeholder),
  // dipakai saat mode edit agar mapel awal tetap terbaca meski disembunyikan dari daftar pilihan.
  final bool isHintAsValue;
  // Nilai pilihan saat ini.
  final T? value;
  // Daftar pilihan dropdown.
  final List<T> items;
  // Fungsi untuk mengubah item menjadi label.
  final String Function(T) label;
  // Callback saat pengguna memilih item.
  final ValueChanged<T?> onChanged;
  // Fungsi untuk memeriksa validitas pilihan.
  final String? Function(T?) validator;

  // Membuat dropdown generik dengan opsi dan callback yang diperlukan.
  const _DropdownField({
    required this.hint,
    this.isHintAsValue = false,
    required this.value,
    required this.items,
    required this.label,
    required this.onChanged,
    required this.validator,
  });

  @override
  // Tampilkan dropdown formulir dengan gaya dan validasi bersama.
  Widget build(BuildContext context) => DecoratedBox(
    // Terapkan sudut membulat dan bayangan kontrol.
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      boxShadow: _fieldShadow,
    ),
    // Dropdown yang menyimpan pilihan, menjalankan validasi, dan menampilkan item.
    child: DropdownButtonFormField<T>(
      // Tetapkan nilai awal dropdown.
      initialValue: value,
      // Gunakan lebar penuh agar label panjang tetap terbaca.
      isExpanded: true,
      // Teruskan perubahan nilai ke pemanggil.
      onChanged: onChanged,
      // Jalankan validasi saat formulir diperiksa.
      validator: validator,
      // Atur bentuk menu dan warna latarnya.
      borderRadius: BorderRadius.circular(12),
      dropdownColor: AppColors.white,
      icon: const Icon(
        Icons.keyboard_arrow_down,
        size: 24,
        color: AppColors.textPrimary,
      ),
      style: AppTextStyle.bodyLarge.copyWith(
        fontSize: 15,
        color: AppColors.textPrimary,
      ),
      hint: Text(
        // Tampilkan label pilihan awal atau petunjuk biasa.
        hint,
        overflow: TextOverflow.ellipsis,
        style: isHintAsValue
            ? AppTextStyle.bodyLarge.copyWith(
                fontSize: 15,
                color: AppColors.textPrimary,
              )
            : AppTextStyle.hint.copyWith(fontSize: 15),
      ),
      decoration: InputDecoration(
        // Gunakan latar putih dan atur jarak isi kontrol.
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        // Atur gaya pesan validasi error.
        errorStyle: AppTextStyle.bodySmall.copyWith(
          fontSize: 12,
          color: AppColors.error,
        ),
        // Atur tampilan batas untuk kondisi normal, fokus, dan error.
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
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
      // Ubah setiap nilai menjadi item dropdown dengan label.
      items: items
          .map(
            (item) => DropdownMenuItem<T>(
              value: item,
              child: Text(
                // Tampilkan label tanpa meluber dari lebar kontrol.
                label(item),
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.bodyLarge.copyWith(fontSize: 15),
              ),
            ),
          )
          .toList(),
    ),
  );
}

// Tombol input untuk memilih waktu mulai atau selesai.
class _TimeField extends StatelessWidget {
  // Label waktu yang ditampilkan, misalnya Mulai atau Selesai.
  final String label;
  // Waktu dalam jumlah menit sejak tengah malam.
  final int menit;
  // Tindakan yang dijalankan saat bidang waktu ditekan.
  final VoidCallback onTap;

  // Membuat bidang waktu dengan label, nilai, dan aksi pemilihan.
  const _TimeField({
    required this.label,
    required this.menit,
    required this.onTap,
  });

  @override
  // Tampilkan label, waktu terformat, dan ikon pemilih waktu.
  Widget build(BuildContext context) => DecoratedBox(
    // Beri latar, batas, sudut, dan bayangan pada kontrol waktu.
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
      boxShadow: _fieldShadow,
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        // Jalankan pemilih waktu saat kontrol disentuh.
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // Tampilkan label waktu.
                      label,
                      style: AppTextStyle.bodySmall.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      // Ubah jumlah menit menjadi teks jam yang mudah dibaca.
                      formatMenit(menit),
                      style: AppTextStyle.bodyLarge.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              // Ikon yang menandakan waktu dapat dipilih.
              const Icon(
                Icons.access_time_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
