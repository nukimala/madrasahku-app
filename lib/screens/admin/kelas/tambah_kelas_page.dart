import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter yang dipakai halaman.

import '../../../models/kelas_model.dart'; // Memakai model untuk mengirim data kelas.
import '../../../services/guru_service.dart'; // Memuat daftar guru yang dapat menjadi wali kelas.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.

// Halaman formulir untuk menambah kelas atau mengubah kelas yang sudah ada.
class TambahKelasPage extends StatefulWidget {
  // Data kelas yang diberikan berarti halaman dibuka dalam mode ubah.
  final KelasItem? kelas;

  // Membuat halaman dengan data kelas opsional dan key dari Flutter.
  const TambahKelasPage({super.key, this.kelas});

  // Membuat state untuk mengelola isian dan proses formulir.
  @override
  State<TambahKelasPage> createState() => _TambahKelasPageState();
}

// Mengelola isian formulir, pilihan dropdown, dan pemuatan daftar guru.
class _TambahKelasPageState extends State<TambahKelasPage> {
  // Kunci untuk menjalankan validasi pada seluruh formulir.
  final _formKey = GlobalKey<FormState>();
  // Controller untuk membaca dan mengelola nama kelas.
  late final TextEditingController _namaController;
  // Controller untuk membaca dan mengelola tahun ajaran.
  late final TextEditingController _tahunController;
  // Menyimpan tingkat kelas yang dipilih.
  late String? _selectedTingkat;
  // Menyimpan wali kelas yang dipilih.
  late String? _selectedWali;
  // Daftar pilihan tingkat yang ditampilkan pada dropdown.
  late List<String> _tingkatList;
  // Daftar pilihan wali kelas yang ditampilkan pada dropdown.
  late List<String> _waliKelasList;
  // Menandakan bahwa daftar guru sedang dimuat.
  bool _isLoadingGuru = true;
  // Menyimpan pesan jika daftar guru gagal dimuat.
  String? _guruLoadError;

  // Label khusus untuk pilihan bahwa wali kelas belum ditentukan.
  static const _waliBelumDitentukan = 'Belum ditentukan';
  // Tingkat yang tersedia secara bawaan untuk kelas baru.
  static const _defaultTingkatList = ['7', '8', '9'];

  @override
  void initState() {
    // Jalankan inisialisasi bawaan State sebelum menyiapkan formulir.
    super.initState();
    // Ambil data awal jika halaman digunakan untuk mengubah kelas.
    final kelas = widget.kelas;
    // Isi nama dengan nilai kelas lama atau biarkan kosong untuk kelas baru.
    _namaController = TextEditingController(text: kelas?.nama);
    // Isi tahun ajaran dengan nilai lama atau tahun ajaran awal.
    _tahunController = TextEditingController(
      text: kelas?.tahunAjaran ?? '2026/2027',
    );
    // Hilangkan spasi pada tingkat lama sebelum menentukan pilihan awal.
    final rawTingkat = kelas?.tingkat.trim();
    // Gunakan tingkat lama yang tidak kosong, atau belum memilih tingkat.
    _selectedTingkat = (rawTingkat != null && rawTingkat.isNotEmpty)
        ? rawTingkat
        : null;
    // Gabungkan tingkat bawaan dengan tingkat lama agar pilihan lama tetap tersedia.
    _tingkatList = <String>{..._defaultTingkatList, ?_selectedTingkat}.toList();

    // Hilangkan spasi pada nama wali kelas dari data lama.
    final rawWali = kelas?.waliKelas?.trim();
    // Gunakan wali lama jika tersedia, atau pilihan belum ditentukan.
    _selectedWali = (rawWali == null || rawWali.isEmpty)
        ? _waliBelumDitentukan
        : rawWali;
    // Sertakan pilihan belum ditentukan serta wali lama pada dropdown.
    _waliKelasList = <String>{_waliBelumDitentukan, ?_selectedWali}.toList();
    // Ambil daftar guru untuk mengisi pilihan wali kelas.
    _loadGuru();
  }

  /// Memuat nama guru dari layanan untuk mengisi pilihan wali kelas.
  Future<void> _loadGuru() async {
    // Tampilkan status pemuatan dan hapus pesan error sebelumnya.
    setState(() {
      _isLoadingGuru = true;
      _guruLoadError = null;
    });
    try {
      // Ambil semua data guru dari layanan.
      final gurus = await GuruService().fetchAll();
      // Hentikan proses jika halaman sudah ditutup.
      if (!mounted) return;
      // Ambil nama guru, hapus spasi, abaikan nama kosong, dan hilangkan duplikat.
      final guruNames = gurus
          .map((g) => g.nama.trim())
          .where((nama) => nama.isNotEmpty)
          .toSet();
      // Perbarui pilihan wali dan tandai pemuatan selesai.
      setState(() {
        _waliKelasList = <String>{
          _waliBelumDitentukan,
          ...guruNames,
          ?_selectedWali,
        }.toList();
        _isLoadingGuru = false;
      });
    } catch (e) {
      // Hentikan proses jika halaman sudah ditutup.
      if (!mounted) return;
      // Simpan pesan kegagalan dan tandai pemuatan selesai.
      setState(() {
        _isLoadingGuru = false;
        _guruLoadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  void dispose() {
    // Bersihkan controller dari memori saat halaman ditutup agar tidak memory leak.
    _namaController.dispose();
    _tahunController.dispose();
    // Jalankan pembersihan bawaan State.
    super.dispose();
  }

  /// Memvalidasi form lalu mengembalikan objek KelasItem ke halaman DataKelasPage.
  void _submit() {
    // Jalankan semua validator pada TextFormField dan DropdownButtonFormField; hentikan jika ada yang tidak valid.
    if (!_formKey.currentState!.validate()) return;
    // Simpan referensi data kelas lama (jika mode Edit) untuk mempertahankan jumlahSiswa.
    final previous = widget.kelas;
    // Tutup halaman form dan kirim objek KelasItem baru ke halaman sebelumnya.
    Navigator.pop(
      context,
      // Susun data dari isian formulir dan pertahankan jumlah siswa sebelumnya.
      KelasItem(
        // Simpan nama setelah spasi di awal dan akhir dihapus.
        nama: _namaController.text.trim(),
        // Simpan tingkat yang sudah dipastikan terisi oleh validasi.
        tingkat: _selectedTingkat!,
        // Jika dipilih 'Belum ditentukan', kirim null ke server agar tidak tersimpan sebagai nama guru.
        waliKelas: _selectedWali == _waliBelumDitentukan ? null : _selectedWali,
        // Simpan tahun ajaran setelah spasi di awal dan akhir dihapus.
        tahunAjaran: _tahunController.text.trim(),
        // Pertahankan jumlah siswa lama, atau gunakan nol untuk kelas baru.
        jumlahSiswa: previous?.jumlahSiswa ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tentukan mode halaman dari ada atau tidaknya data kelas awal.
    final isEditing = widget.kelas != null;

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
                    Text(
                      isEditing ? 'Ubah Data Kelas' : 'Tambah Data Kelas',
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
      // Jaga konten agar tidak tertutup area sistem seperti status bar.
            child: SafeArea(
              top: false,
        child: Column(
          children: [
            // Beri area formulir ruang yang tersisa pada halaman.
            Expanded(
              // Izinkan formulir digulir jika tinggi layar terbatas.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                // Hubungkan semua isian ke kunci validasi formulir.
                child: Form(
                  key: _formKey,
                  // Susun label dan input secara vertikal.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Label untuk kolom nama kelas.
                      const _FieldLabel('Nama Kelas'),
                      // Input nama kelas dengan validasi wajib diisi.
                      _TextInput(
                        controller: _namaController,
                        hint: 'Contoh: 8A',
                        // Tolak nama yang kosong atau hanya berisi spasi.
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Nama kelas wajib diisi'
                            : null,
                      ),
                      // Jarak sebelum isian tingkat kelas.
                      const SizedBox(height: 20),
                      // Label untuk pilihan tingkat kelas.
                      const _FieldLabel('Tingkat'),
                      // Dropdown tingkat yang wajib dipilih.
                      _DropdownInput(
                        hint: 'Pilih Tingkat',
                        value: _selectedTingkat,
                        items: _tingkatList,
                        // Simpan tingkat baru saat pilihan dropdown berubah.
                        onChanged: (value) =>
                            setState(() => _selectedTingkat = value),
                        // Tolak formulir jika tingkat belum dipilih.
                        validator: (value) =>
                            value == null ? 'Pilih tingkat kelas' : null,
                      ),
                      // Jarak sebelum isian wali kelas.
                      const SizedBox(height: 20),
                      // Label untuk pilihan wali kelas.
                      const _FieldLabel('Wali Kelas'),
                      // Dropdown wali kelas dengan petunjuk sesuai status pemuatan.
                      _DropdownInput(
                        hint: _isLoadingGuru
                            ? 'Memuat daftar guru...'
                            : 'Pilih Wali Kelas',
                        value: _selectedWali,
                        items: _waliKelasList,
                        // Simpan wali baru saat pilihan dropdown berubah.
                        onChanged: (value) =>
                            setState(() => _selectedWali = value),
                        // Wali kelas boleh belum ditentukan.
                        validator: (_) => null,
                      ),
                      // Tampilkan keterangan saat daftar guru sedang dimuat.
                      if (_isLoadingGuru)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Memuat daftar guru dari server...',
                            style: AppTextStyle.bodySmall,
                          ),
                        )
                      // Tampilkan error dan tombol ulang jika pemuatan guru gagal.
                      else if (_guruLoadError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Gagal memuat daftar guru: $_guruLoadError',
                                  style: AppTextStyle.bodySmall.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                              TextButton(
                                // Coba muat kembali daftar guru.
                                onPressed: _loadGuru,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      // Jarak sebelum isian tahun ajaran.
                      const SizedBox(height: 20),
                      // Label untuk kolom tahun ajaran.
                      const _FieldLabel('Tahun Ajaran'),
                      // Input tahun ajaran dengan validasi wajib diisi.
                      _TextInput(
                        controller: _tahunController,
                        hint: 'Contoh: 2026/2027',
                        // Tolak tahun ajaran yang kosong atau hanya berisi spasi.
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Tahun ajaran wajib diisi'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Letakkan tombol simpan di bagian bawah formulir.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                // Buat tombol memenuhi lebar area yang tersedia.
                width: double.infinity,
                // Tetapkan tinggi tombol simpan.
                height: 54,
                child: ElevatedButton(
                  // Validasi formulir lalu kirim data ke halaman sebelumnya.
                  onPressed: _submit,
                  // Atur warna, elevasi, dan bentuk tombol.
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  // Tampilkan label tombol sesuai mode tambah atau ubah.
                  child: Text(
                    isEditing ? 'Simpan Perubahan' : '+ Tambah Data Kelas',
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
}

// Widget kecil untuk menampilkan label di atas kolom formulir.
class _FieldLabel extends StatelessWidget {
  // Teks label yang akan ditampilkan.
  final String text;

  // Membuat label dengan teks yang diberikan.
  const _FieldLabel(this.text);

  @override
  // Tampilkan teks dengan jarak bawah dan gaya label aplikasi.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: AppTextStyle.label.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

// Input teks dengan dekorasi dan validator yang dapat digunakan ulang.
class _TextInput extends StatelessWidget {
  // Controller untuk membaca atau mengubah isi input.
  final TextEditingController controller;
  // Petunjuk yang tampil saat input masih kosong.
  final String hint;
  // Fungsi untuk memeriksa apakah nilai input valid.
  final String? Function(String?) validator;

  // Membuat input teks dengan controller, petunjuk, dan validator.
  const _TextInput({
    required this.controller,
    required this.hint,
    required this.validator,
  });

  @override
  // Buat kotak input dengan dekorasi aplikasi.
  Widget build(BuildContext context) => DecoratedBox(
    // Beri sudut membulat dan bayangan ringan pada input.
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 6,
          offset: Offset(0, 1),
        ),
      ],
    ),
    // Kolom teks yang menjalankan validasi dari pemanggil.
    child: TextFormField(
      controller: controller,
      validator: validator,
      style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
      // Gunakan dekorasi bersama untuk seluruh input formulir.
      decoration: _inputDecoration(hint),
    ),
  );
}

// Dropdown generik untuk pilihan tingkat maupun wali kelas.
class _DropdownInput extends StatelessWidget {
  // Petunjuk yang tampil sebelum ada nilai yang dipilih.
  final String hint;
  // Nilai yang sedang dipilih, atau null jika belum ada pilihan.
  final String? value;
  // Daftar pilihan yang ditampilkan pada dropdown.
  final List<String> items;
  // Callback yang menerima pilihan baru.
  final ValueChanged<String?> onChanged;
  // Fungsi untuk memeriksa apakah pilihan dropdown valid.
  final String? Function(String?) validator;

  // Membuat dropdown dengan nilai, pilihan, callback, dan validator.
  const _DropdownInput({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    // Hapus duplikat item menggunakan Set agar DropdownButtonFormField tidak error.
    final uniqueItems = items.toSet().toList();
    // Pastikan value yang terpilih benar-benar ada di dalam uniqueItems; jika tidak, jadikan null.
    final safeValue = (value != null && uniqueItems.contains(value))
        ? value
        : null;

    // Bungkus dropdown dengan dekorasi yang sama seperti input teks.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 1),
          ),
        ],
      ),
      // Dropdown formulir yang mendukung validasi dan nilai awal yang aman.
      child: DropdownButtonFormField<String>(
        initialValue: safeValue,
        // Sebarkan isi dropdown selebar area yang tersedia.
        isExpanded: true,
        // Validasi pilihan saat formulir dikirim.
        validator: validator,
        // Teruskan perubahan pilihan ke halaman pemanggil.
        onChanged: onChanged,
        // Atur bentuk sudut menu dropdown.
        borderRadius: BorderRadius.circular(12),
        // Gunakan ikon panah bawah dengan warna tema.
        icon: const Icon(
          Icons.keyboard_arrow_down,
          size: 28,
          color: AppColors.textPrimary,
        ),
        // Gunakan dekorasi input bersama.
        decoration: _inputDecoration(hint),
        // Atur gaya teks pilihan.
        style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
        // Gunakan warna latar dropdown dari tema.
        dropdownColor: AppColors.white,
        // Tampilkan petunjuk saat belum ada pilihan.
        hint: Text(hint, style: AppTextStyle.hint.copyWith(fontSize: 15)),
        // Ubah setiap nilai menjadi pilihan dropdown.
        items: uniqueItems
            .map((item) => DropdownMenuItem(value: item, child: Text(item)))
            .toList(),
      ),
    );
  }
}

// Membuat dekorasi input yang dipakai oleh kolom teks dan dropdown.
InputDecoration _inputDecoration(String hint) => InputDecoration(
  // Tampilkan teks petunjuk dan gaya teksnya.
  hintText: hint,
  hintStyle: AppTextStyle.hint.copyWith(fontSize: 15),
  // Aktifkan latar isian dan gunakan warna putih.
  filled: true,
  fillColor: AppColors.white,
  // Atur jarak teks dari sisi dalam input.
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  // Hilangkan garis batas untuk kondisi normal.
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  ),
  // Hilangkan garis batas saat input aktif.
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  ),
  // Tampilkan garis warna utama saat input sedang difokuskan.
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
  ),
  // Tampilkan garis warna error saat nilai input tidak valid.
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.error),
  ),
  // Gunakan garis error yang lebih tegas saat input error difokuskan.
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.error, width: 1.2),
  ),
);
