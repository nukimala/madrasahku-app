import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter yang dipakai halaman.

import '../../../models/mapel_model.dart'; // Memakai model untuk menyusun data mata pelajaran.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.

// Halaman formulir untuk menambah atau mengubah mata pelajaran.
class TambahMapelPage extends StatefulWidget {
  // Data mapel yang diberikan berarti halaman dibuka dalam mode ubah.
  final MapelItem? mapel;

  // Membuat halaman dengan data mapel opsional.
  const TambahMapelPage({super.key, this.mapel});

  // Membuat state untuk mengelola isian dan validasi formulir.
  @override
  State<TambahMapelPage> createState() => _TambahMapelPageState();
}

// Mengelola nilai input dan pilihan kelompok mata pelajaran.
class _TambahMapelPageState extends State<TambahMapelPage> {
  // Kunci untuk menjalankan validasi pada seluruh formulir.
  final _formKey = GlobalKey<FormState>();
  // Controller untuk membaca dan mengelola nama mata pelajaran.
  late final TextEditingController _namaController;
  // Controller untuk membaca dan mengelola kode mata pelajaran.
  late final TextEditingController _kodeController;
  // Controller untuk membaca dan mengelola deskripsi mata pelajaran.
  late final TextEditingController _deskripsiController;
  // Menyimpan kelompok mata pelajaran yang sedang dipilih.
  late String? _selectedKelompok;

  // Kelompok yang tersedia untuk dipilih pada formulir.
  static const _kelompokList = [kelompokPai, kelompokUmum];

  @override
  void initState() {
    // Jalankan inisialisasi bawaan State.
    super.initState();
    // Jika widget.mapel ada isinya berarti mode edit; jika null berarti mode tambah baru.
    final mapel = widget.mapel;
    // Isi kolom dengan data lama, atau biarkan kosong untuk mapel baru.
    _namaController = TextEditingController(text: mapel?.nama);
    _kodeController = TextEditingController(text: mapel?.kode);
    _deskripsiController = TextEditingController(text: mapel?.deskripsi);
    // Pilih kelompok lama jika tersedia.
    _selectedKelompok = mapel?.kelompok;
  }

  @override
  void dispose() {
    // Lepaskan controller agar tidak tetap menggunakan memori setelah halaman ditutup.
    _namaController.dispose();
    _kodeController.dispose();
    _deskripsiController.dispose();
    // Jalankan pembersihan bawaan State.
    super.dispose();
  }

  /// Memvalidasi input form lalu mengembalikan objek MapelItem ke halaman DataMapelPage.
  void _submit() {
    // Hentikan proses jika ada input wajib yang belum valid.
    if (!_formKey.currentState!.validate()) return;
    // Simpan referensi mapel sebelumnya untuk mempertahankan status aktif.
    final previous = widget.mapel;
    // Tutup halaman dan kirim objek mapel ke halaman sebelumnya.
    Navigator.pop(
      context,
      MapelItem(
        // Simpan nama setelah spasi di awal dan akhir dihapus.
        nama: _namaController.text.trim(),
        // Simpan kode setelah spasi di awal dan akhir dihapus.
        kode: _kodeController.text.trim(),
        // Simpan deskripsi setelah spasi di awal dan akhir dihapus.
        deskripsi: _deskripsiController.text.trim(),
        // Simpan kelompok yang sudah dipastikan terisi oleh validasi.
        kelompok: _selectedKelompok!,
        // Pertahankan status lama atau aktifkan mapel baru secara bawaan.
        aktif: previous?.aktif ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tentukan mode tambah atau ubah dari data awal yang diberikan.
    final isEditing = widget.mapel != null;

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
                      isEditing
                          ? 'Ubah Mata Pelajaran'
                          : 'Tambah Mata Pelajaran',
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
            // Gunakan sisa tinggi halaman untuk formulir yang bisa digulir.
            Expanded(
              // Izinkan pengguna menggulir formulir pada layar yang pendek.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                // Hubungkan semua isian dengan validasi formulir.
                child: Form(
                  key: _formKey,
                  // Susun label dan input dari atas ke bawah.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Label untuk input nama mata pelajaran.
                      const _FieldLabel('Nama Mata Pelajaran'),
                      // Input nama yang wajib diisi.
                      _TextInput(
                        controller: _namaController,
                        hint: 'Masukkan nama mata pelajaran',
                        // Tolak nama yang kosong atau hanya berisi spasi.
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Nama mata pelajaran wajib diisi'
                            : null,
                      ),
                      // Jarak sebelum pilihan kelompok mata pelajaran.
                      const SizedBox(height: 20),
                      // Label untuk dropdown kelompok.
                      const _FieldLabel('Kelompok Mata Pelajaran'),
                      // Dropdown kelompok yang wajib dipilih.
                      _DropdownInput(
                        hint: 'Pilih kelompok mata pelajaran',
                        value: _selectedKelompok,
                        items: _kelompokList,
                        // Simpan kelompok baru saat pilihan berubah.
                        onChanged: (value) =>
                            setState(() => _selectedKelompok = value),
                        // Minta pengguna memilih kelompok sebelum menyimpan.
                        validator: (value) => value == null
                            ? 'Pilih kelompok mata pelajaran'
                            : null,
                      ),
                      // Jarak sebelum input kode mapel.
                      const SizedBox(height: 20),
                      // Label untuk input kode mata pelajaran.
                      const _FieldLabel('Kode Mapel'),
                      // Input kode yang wajib diisi.
                      _TextInput(
                        controller: _kodeController,
                        hint: 'Contoh: MTK',
                        // Tolak kode yang kosong atau hanya berisi spasi.
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Kode mapel wajib diisi'
                            : null,
                      ),
                      // Jarak sebelum input deskripsi.
                      const SizedBox(height: 20),
                      // Label untuk deskripsi mata pelajaran.
                      const _FieldLabel('Deskripsi'),
                      // Deskripsi bersifat opsional dan dapat memakai beberapa baris.
                      _TextInput(
                        controller: _deskripsiController,
                        hint: 'Opsional',
                        maxLines: 5,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Tempatkan tombol simpan di bagian bawah halaman.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                // Buat tombol selebar area yang tersedia.
                width: double.infinity,
                // Tetapkan tinggi tombol simpan.
                height: 54,
                child: ElevatedButton(
                  // Validasi formulir lalu kirim data mapel ke halaman sebelumnya.
                  onPressed: _submit,
                  // Atur warna, bayangan, dan bentuk tombol.
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  // Tampilkan label tombol sesuai mode halaman.
                  child: Text(
                    isEditing ? 'Simpan Perubahan' : '+ Tambah Mata Pelajaran',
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

// Widget kecil untuk menampilkan label di atas input formulir.
class _FieldLabel extends StatelessWidget {
  // Teks label yang akan ditampilkan.
  final String text;

  // Membuat label berdasarkan teks yang diberikan.
  const _FieldLabel(this.text);

  @override
  // Tampilkan label dengan jarak bawah dan gaya teks aplikasi.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: AppTextStyle.label.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

// Input teks yang dapat dipakai untuk nama, kode, atau deskripsi mapel.
class _TextInput extends StatelessWidget {
  // Controller untuk membaca atau mengubah teks input.
  final TextEditingController controller;
  // Petunjuk yang muncul ketika input masih kosong.
  final String hint;
  // Fungsi validasi opsional untuk memeriksa nilai input.
  final String? Function(String?)? validator;
  // Jumlah baris input; nilai lebih besar cocok untuk deskripsi.
  final int maxLines;

  // Membuat input teks dengan pengaturan dan validasi yang diberikan.
  const _TextInput({
    required this.controller,
    required this.hint,
    this.validator,
    this.maxLines = 1,
  });

  @override
  // Buat input dengan dekorasi yang konsisten.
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
    // Kolom formulir yang terhubung ke controller dan validator.
    child: TextFormField(
      controller: controller,
      validator: validator,
      // Atur jumlah baris yang dapat ditampilkan.
      maxLines: maxLines,
      style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
      // Gunakan dekorasi input bersama.
      decoration: _inputDecoration(hint),
    ),
  );
}

// Dropdown untuk memilih kelompok mata pelajaran.
class _DropdownInput extends StatelessWidget {
  // Petunjuk sebelum pengguna memilih nilai.
  final String hint;
  // Kelompok yang sedang dipilih, atau null jika belum dipilih.
  final String? value;
  // Pilihan kelompok yang dapat ditampilkan.
  final List<String> items;
  // Callback yang menerima pilihan baru.
  final ValueChanged<String?> onChanged;
  // Fungsi yang memeriksa apakah pilihan valid.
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
  // Buat dropdown di dalam kotak dengan dekorasi input.
  Widget build(BuildContext context) => DecoratedBox(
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
    // Dropdown formulir dengan validasi dan daftar pilihan.
    child: DropdownButtonFormField<String>(
      // Tampilkan kelompok yang sedang dipilih.
      value: value,
      // Gunakan lebar penuh agar teks pilihan mudah dibaca.
      isExpanded: true,
      // Validasi pilihan saat formulir dikirim.
      validator: validator,
      // Beri tahu halaman saat pilihan berubah.
      onChanged: onChanged,
      // Atur bentuk sudut menu dropdown.
      borderRadius: BorderRadius.circular(12),
      // Tampilkan ikon panah bawah dengan warna tema.
      icon: const Icon(
        Icons.keyboard_arrow_down,
        size: 28,
        color: AppColors.textPrimary,
      ),
      // Gunakan dekorasi yang sama seperti input teks.
      decoration: _inputDecoration(hint),
      // Atur gaya teks pilihan.
      style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
      // Gunakan warna latar dropdown dari tema.
      dropdownColor: AppColors.white,
      // Tampilkan petunjuk saat belum ada pilihan.
      hint: Text(hint, style: AppTextStyle.hint.copyWith(fontSize: 15)),
      // Ubah setiap nilai menjadi item dropdown.
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
    ),
  );
}

// Membuat dekorasi input yang digunakan kolom teks dan dropdown.
InputDecoration _inputDecoration(String hint) => InputDecoration(
  // Tampilkan petunjuk dan atur gaya teksnya.
  hintText: hint,
  hintStyle: AppTextStyle.hint.copyWith(fontSize: 15),
  // Aktifkan latar isian dan gunakan warna putih.
  filled: true,
  fillColor: AppColors.white,
  // Atur jarak isi dari sisi input.
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  // Hilangkan garis batas untuk tampilan normal.
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  ),
  // Hilangkan garis batas saat input dapat digunakan.
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  ),
  // Gunakan warna utama saat input sedang difokuskan.
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
  ),
  // Tampilkan garis error ketika nilai tidak valid.
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.error),
  ),
  // Tampilkan garis error yang lebih tegas saat input error difokuskan.
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.error, width: 1.2),
  ),
);
