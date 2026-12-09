import 'package:flutter/material.dart'; // Komponen UI Flutter.

import '../../../models/guru_model.dart'; // Model GuruItem untuk menampung data form guru.
import '../../../services/guru_service.dart'; // Service API untuk mengambil daftar mata pelajaran dari server.
import '../../../utilis/app_colors.dart'; // Palet warna tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Gaya teks standar aplikasi.

/// Halaman Form Tambah / Edit Data Guru (Role Admin).
/// Jika parameter [guru] bernilai null maka mode Tambah; jika terisi maka mode Edit.
class TambahGuruPage extends StatefulWidget {
  final GuruItem? guru;
  // Daftar guru yang sudah ada, digunakan untuk validasi duplikasi (nama, NIP, email, telepon).
  final List<GuruItem> existingGuruList;

  const TambahGuruPage({
    super.key,
    this.guru,
    this.existingGuruList = const [],
  });

  @override
  State<TambahGuruPage> createState() => _TambahGuruPageState();
}

/// Mengelola controller input, daftar mapel dinamis dari API, validasi form, dan pengembalian hasil form.
class _TambahGuruPageState extends State<TambahGuruPage> {
  // Key untuk memicu validasi seluruh TextFormField & DropdownButtonFormField sekaligus.
  final _formKey = GlobalKey<FormState>();
  final _guruService = GuruService();

  // Controller untuk setiap kolom input teks pada form guru.
  final _namaController = TextEditingController();
  final _nipController = TextEditingController();
  final _emailController = TextEditingController();
  final _teleponController = TextEditingController();

  // Mata pelajaran yang sedang dipilih pada dropdown.
  String? _selectedMapel;

  // Daftar pilihan mata pelajaran yang diambil dari endpoint /mata-pelajaran.
  List<String> _mapelList = [];
  bool _isLoadingMapel = true;
  String? _mapelLoadError;

  // Getter penentu apakah halaman sedang berada dalam mode Edit.
  bool get _isEditing => widget.guru != null;

  @override
  void initState() {
    super.initState();
    final guru = widget.guru;
    // Jika mode Edit, isi awal semua controller dan dropdown dengan data guru yang ada.
    if (guru != null) {
      _namaController.text = guru.nama;
      _nipController.text = guru.nipNuptk;
      _emailController.text = guru.email;
      _teleponController.text = guru.telepon;
      final mapel = guru.mapel.trim();
      if (mapel.isNotEmpty) {
        _selectedMapel = mapel;
        // Masukkan nilai awal ke _mapelList agar dropdown tidak error sebelum API selesai dimuat.
        _mapelList = [mapel];
      }
    }
    // Muat daftar lengkap mata pelajaran dari API secara asinkron.
    _loadMapel();
  }

  /// Mengambil daftar mata pelajaran dari server untuk mengisi pilihan dropdown.
  Future<void> _loadMapel() async {
    setState(() {
      _isLoadingMapel = true;
      _mapelLoadError = null;
    });
    try {
      final list = await _guruService.fetchMapel();
      if (!mounted) return;
      final fetched = list
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
      setState(() {
        // Pertahankan _selectedMapel bila belum ada di daftar server (misalnya data lama).
        _mapelList = <String>{
          if (_selectedMapel != null && !fetched.contains(_selectedMapel))
            _selectedMapel!,
          ...fetched,
        }.toList();
        _isLoadingMapel = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMapel = false;
        _mapelLoadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  void dispose() {
    // Bebaskan seluruh TextEditingController saat halaman ditutup.
    _namaController.dispose();
    _nipController.dispose();
    _emailController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  /// Mengecek apakah nilai yang diinput sudah dipakai oleh guru lain di [existingGuruList].
  /// Data guru yang sedang diedit dikecualikan agar tidak dianggap duplikat dengan dirinya sendiri.
  bool _isDuplicate(bool Function(GuruItem item) predicate) {
    final currentId = widget.guru?.id;
    return widget.existingGuruList.any((item) {
      if (currentId != null && item.id == currentId) return false;
      if (widget.guru != null && identical(item, widget.guru)) return false;
      return predicate(item);
    });
  }

  /// Memvalidasi form lalu mengirim objek [GuruItem] hasil input kembali ke [DataGuruPage].
  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      GuruItem(
        id: widget.guru?.id,
        nama: _namaController.text.trim(),
        nipNuptk: _nipController.text.trim(),
        mapel: _selectedMapel!,
        email: _emailController.text.trim(),
        telepon: _teleponController.text.trim(),
        aktif: widget.guru?.aktif ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: 64,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back,
              color: AppColors.textPrimary, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEditing ? 'Edit Data Guru' : 'Tambah Data Guru',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 20),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Area form yang dapat di-scroll agar tidak tertutup keyboard.
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Input Nama Lengkap (wajib & cek duplikasi)
                      const _FieldLabel('Nama Lengkap'),
                      _AppTextField(
                        controller: _namaController,
                        hint: 'Masukkan nama guru',
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Nama wajib diisi';
                          }
                          if (_isDuplicate(
                            (g) =>
                                g.nama.trim().toLowerCase() ==
                                v.trim().toLowerCase(),
                          )) {
                            return 'Nama guru sudah terdaftar';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Input NIP/NUPTK (opsional, namun dicek unik jika diisi)
                      const _FieldLabel('NIP/NUPTK (Opsional)'),
                      _AppTextField(
                        controller: _nipController,
                        hint: 'Masukkan NIP atau NUPTK (opsional)',
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v != null &&
                              v.trim().isNotEmpty &&
                              _isDuplicate(
                                (g) => g.nipNuptk.trim() == v.trim(),
                              )) {
                            return 'NIP/NUPTK sudah dipakai';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Dropdown Mata Pelajaran (data diambil dari server)
                      const _FieldLabel('Mata pembelajaran'),
                      _AppDropdown(
                        hint: _isLoadingMapel
                            ? 'Memuat daftar mata pelajaran...'
                            : 'Pilih Mata Pelajaran',
                        value: _selectedMapel,
                        items: _mapelList,
                        onChanged: (v) => setState(() => _selectedMapel = v),
                        validator: (v) =>
                            v == null ? 'Pilih mata pelajaran' : null,
                      ),
                      // Informasi status pemuatan atau tombol coba lagi jika fetch mapel gagal.
                      if (_isLoadingMapel)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Memuat daftar mata pelajaran dari server...',
                            style: AppTextStyle.bodySmall,
                          ),
                        )
                      else if (_mapelLoadError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Gagal memuat mata pelajaran: $_mapelLoadError',
                                  style: AppTextStyle.bodySmall.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _loadMapel,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 20),

                      // Input Email (wajib, harus mengandung '@', & tidak boleh duplikat)
                      const _FieldLabel('Email'),
                      _AppTextField(
                        controller: _emailController,
                        hint: 'Masukkan Email',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Email wajib diisi';
                          }
                          if (!v.contains('@')) return 'Email tidak valid';
                          if (_isDuplicate(
                            (g) =>
                                g.email.trim().toLowerCase() ==
                                v.trim().toLowerCase(),
                          )) {
                            return 'Email sudah dipakai';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Input No. Telepon (opsional, dicek duplikasi jika diisi)
                      const _FieldLabel('No. Telepon (Opsional)'),
                      _AppTextField(
                        controller: _teleponController,
                        hint: 'Masukkan Nomer Telepon (opsional)',
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          if (v != null &&
                              v.trim().isNotEmpty &&
                              _isDuplicate(
                                (g) => g.telepon.trim() == v.trim(),
                              )) {
                            return 'Nomor telepon sudah dipakai';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Placeholder area unggah foto profil guru
                      const _FieldLabel('Foto'),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          // TODO: pakai image_picker untuk memilih foto
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Pilih foto belum tersedia'),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          height: 120,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1EDED),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 6,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Pilih Foto',
                            style: AppTextStyle.bodySmall.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Tombol simpan di bagian bawah layar (teks menyesuaikan mode Tambah/Edit).
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _isEditing ? 'Simpan Perubahan' : '+ Tambah Data Guru',
                    style: AppTextStyle.button.copyWith(fontSize: 16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Komponen form ----------

const _fieldShadow = [
  BoxShadow(
    color: Color(0x1F000000),
    blurRadius: 8,
    offset: Offset(0, 2),
  ),
];

/// Widget label judul untuk setiap field input form.
class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTextStyle.label.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Dekorasi standar input field (sudut membulat, border hijau saat fokus, merah saat validasi gagal).
InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyle.hint.copyWith(fontSize: 15),
    isDense: true,
    filled: true,
    fillColor: AppColors.inputBackground,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    errorStyle: const TextStyle(fontSize: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.error, width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.error, width: 1.5),
    ),
  );
}

/// Wrapper [TextFormField] dengan bayangan lembut dan gaya seragam.
class _AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _AppTextField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: _fieldShadow,
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
        decoration: _inputDecoration(hint),
      ),
    );
  }
}

/// Wrapper [DropdownButtonFormField] yang menyaring item duplikat agar tidak memicu assertion error.
class _AppDropdown extends StatelessWidget {
  final String hint;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  const _AppDropdown({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    // Pastikan daftar opsi unik dan nilai awal memang ada di dalam daftar opsi.
    final uniqueItems = items.toSet().toList();
    final safeValue = (value != null && uniqueItems.contains(value))
        ? value
        : null;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: _fieldShadow,
      ),
      child: DropdownButtonFormField<String>(
        initialValue: safeValue,
        isExpanded: true,
        validator: validator,
        onChanged: onChanged,
        borderRadius: BorderRadius.circular(12),
        icon: const Icon(Icons.keyboard_arrow_down,
            size: 28, color: AppColors.textPrimary),
        decoration: _inputDecoration(hint),
        style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
        dropdownColor: AppColors.white,
        hint: Text(hint, style: AppTextStyle.hint.copyWith(fontSize: 15)),
        items: uniqueItems
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
      ),
    );
  }
}