import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter.

import '../../../models/admin_profile_model.dart'; // Menyediakan tipe data profil admin.
import '../../../services/auth_service.dart'; // Menyimpan perubahan profil ke akun.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.

// Halaman formulir untuk mengubah informasi profil administrator.
class EditAdminProfilePage extends StatefulWidget {
  // Profil awal yang menjadi sumber nilai formulir.
  final AdminProfile profile;

  // Membuat halaman edit dengan profil yang akan diubah.
  const EditAdminProfilePage({super.key, required this.profile});

  // Membuat state untuk mengelola kolom dan penyimpanan formulir.
  @override
  State<EditAdminProfilePage> createState() => _EditAdminProfilePageState();
}

class _EditAdminProfilePageState extends State<EditAdminProfilePage> {
  // Kunci untuk menjalankan validasi pada seluruh formulir.
  final _formKey = GlobalKey<FormState>();
  // Controller untuk kolom nama lengkap.
  late final TextEditingController _nameController;
  // Controller untuk kolom email.
  late final TextEditingController _emailController;
  // Controller untuk kolom username.
  late final TextEditingController _usernameController;
  // Controller untuk kolom nomor telepon.
  late final TextEditingController _phoneController;

  @override
  void initState() {
    // Jalankan inisialisasi bawaan State.
    super.initState();
    // Isi setiap kolom dengan informasi dari profil saat ini.
    _nameController = TextEditingController(text: widget.profile.namaLengkap);
    _emailController = TextEditingController(text: widget.profile.email);
    _usernameController = TextEditingController(text: widget.profile.username);
    _phoneController = TextEditingController(text: widget.profile.nomorTelepon);
  }

  @override
  void dispose() {
    // Lepaskan semua controller saat halaman ditutup.
    _nameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    // Jalankan pembersihan bawaan State.
    super.dispose();
  }

  /// Memvalidasi formulir lalu menyimpan perubahan profil ke server.
  Future<void> _save() async {
    // Jangan kirim data jika ada kolom yang tidak valid.
    if (!_formKey.currentState!.validate()) return;

    // Kirim nilai yang sudah dibersihkan dari spasi di awal dan akhir.
    final ok = await AuthService.instance.updateProfile(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      username: _usernameController.text.trim(),
      noHp: _phoneController.text.trim(),
    );
    // Jangan mengakses UI jika halaman sudah ditutup.
    if (!mounted) return;
    if (!ok) {
      // Beri tahu pengguna jika server tidak berhasil menyimpan perubahan.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan profil ke server. Coba lagi.'),
        ),
      );
      return;
    }

    // Tutup halaman dengan hasil berhasil agar halaman sebelumnya diperbarui.
    Navigator.pop(context, true);
  }

  @override
  // Bangun formulir edit beserta tombol simpan.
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
                    'Edit Profil',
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
          // Gunakan sisa ruang untuk formulir yang dapat digulir.
          Expanded(
            // Izinkan gulir jika formulir lebih tinggi dari layar.
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              // Hubungkan semua input dengan validator formulir.
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kolom nama lengkap wajib diisi.
                    _ProfileField(
                      label: 'Nama Lengkap',
                      controller: _nameController,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nama lengkap wajib diisi'
                          : null,
                    ),
                    // Kolom email wajib diisi dan harus berformat email.
                    _ProfileField(
                      label: 'Email',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        // Tolak email yang kosong.
                        if (value == null || value.trim().isEmpty) {
                          return 'Email wajib diisi';
                        }
                        // Pastikan teks mengikuti format alamat email.
                        if (!RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value.trim())) {
                          return 'Format email tidak valid';
                        }
                        // Nilai valid jika lolos kedua pemeriksaan.
                        return null;
                      },
                    ),
                    // Kolom username wajib diisi.
                    _ProfileField(
                      label: 'Username',
                      controller: _usernameController,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Username wajib diisi'
                          : null,
                    ),
                    // Kolom nomor telepon wajib diisi dan memakai papan angka telepon.
                    _ProfileField(
                      label: 'No. Telepon',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nomor telepon wajib diisi'
                          : null,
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
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                // Jalankan validasi dan penyimpanan profil.
                onPressed: _save,
                // Atur warna, bayangan, dan bentuk tombol.
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                // Tampilkan label tombol penyimpanan.
                child: Text(
                  'Simpan Perubahan',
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

class _ProfileField extends StatelessWidget {
  // Label yang ditampilkan untuk kolom.
  final String label;
  // Controller untuk membaca dan mengelola isi kolom.
  final TextEditingController controller;
  // Tipe papan ketik opsional, misalnya email atau telepon.
  final TextInputType? keyboardType;
  // Fungsi untuk memeriksa nilai kolom.
  final String? Function(String?) validator;

  // Membuat kolom profil dengan label, controller, dan validator.
  const _ProfileField({
    required this.label,
    required this.controller,
    required this.validator,
    this.keyboardType,
  });

  @override
  // Tampilkan label dan kolom input dengan jarak yang konsisten.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            // Tampilkan nama kolom sebagai label.
            label,
            style: AppTextStyle.label.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        TextFormField(
          // Hubungkan kolom dengan controller dan aturan validasi.
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: AppTextStyle.bodyLarge.copyWith(fontSize: 16),
          decoration: InputDecoration(
            // Gunakan latar putih dan atur jarak isi kolom.
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            // Hilangkan garis batas untuk kondisi normal.
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            // Hilangkan garis batas saat kolom dapat digunakan.
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            // Tampilkan garis warna utama saat kolom difokuskan.
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
