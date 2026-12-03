import 'package:flutter/material.dart';

import '../../../models/guru_model.dart';
import '../../../services/guru_service.dart';
import '../../../utilis/app_colors.dart';
import '../../../utilis/app_text_style.dart';

class TambahGuruPage extends StatefulWidget {
  final GuruItem? guru;
  final List<GuruItem> existingGuruList;

  const TambahGuruPage({
    super.key,
    this.guru,
    this.existingGuruList = const [],
  });

  @override
  State<TambahGuruPage> createState() => _TambahGuruPageState();
}

class _TambahGuruPageState extends State<TambahGuruPage> {
  final _formKey = GlobalKey<FormState>();
  final _guruService = GuruService();

  final _namaController = TextEditingController();
  final _nipController = TextEditingController();
  final _emailController = TextEditingController();
  final _teleponController = TextEditingController();

  String? _selectedMapel;

  List<String> _mapelList = [];
  bool _isLoadingMapel = true;
  String? _mapelLoadError;

  bool get _isEditing => widget.guru != null;

  @override
  void initState() {
    super.initState();
    final guru = widget.guru;
    if (guru != null) {
      _namaController.text = guru.nama;
      _nipController.text = guru.nipNuptk;
      _emailController.text = guru.email;
      _teleponController.text = guru.telepon;
      final mapel = guru.mapel.trim();
      if (mapel.isNotEmpty) {
        _selectedMapel = mapel;
        _mapelList = [mapel];
      }
    }
    _loadMapel();
  }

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
    _namaController.dispose();
    _nipController.dispose();
    _emailController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  bool _isDuplicate(bool Function(GuruItem item) predicate) {
    final currentId = widget.guru?.id;
    return widget.existingGuruList.any((item) {
      if (currentId != null && item.id == currentId) return false;
      if (widget.guru != null && identical(item, widget.guru)) return false;
      return predicate(item);
    });
  }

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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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

            // Tombol bawah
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