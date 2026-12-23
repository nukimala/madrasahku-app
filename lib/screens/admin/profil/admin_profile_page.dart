import 'package:flutter/material.dart'; // Menyediakan komponen UI Flutter.

import '../../../services/auth_service.dart'; // Mengakses data profil dan tindakan akun.
import '../../../utilis/app_colors.dart'; // Memakai warna dari tema aplikasi.
import '../../../utilis/app_text_style.dart'; // Memakai gaya teks dari tema aplikasi.
import '../../auth/login_page.dart'; // Tujuan navigasi setelah pengguna keluar.
import 'edit_admin_profile_page.dart'; // Formulir untuk mengubah data profil admin.

// Halaman yang menampilkan informasi dan pengaturan akun administrator.
class AdminProfilePage extends StatefulWidget {
  // Membuat halaman profil dengan key opsional dari Flutter.
  const AdminProfilePage({super.key});

  // Membuat state untuk menjalankan tindakan akun.
  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  // Gunakan instance autentikasi bersama untuk membaca dan mengubah akun.
  AuthService get _authService => AuthService.instance;

  /// Membuka formulir edit lalu menyegarkan profil jika ada perubahan.
  Future<void> _editProfile() async {
    // Tunggu hasil edit; true berarti perubahan berhasil disimpan.
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditAdminProfilePage(profile: _authService.adminProfile),
      ),
    );
    // Bangun ulang halaman jika data berubah dan halaman masih aktif.
    if (updated == true && mounted) setState(() {});
  }

  /// Memvalidasi dan mengirim perubahan password melalui dialog.
  Future<void> _changePassword() async {
    // Controller untuk menerima password saat ini.
    final currentPasswordController = TextEditingController();
    // Controller untuk menerima password baru.
    final newPasswordController = TextEditingController();
    // Controller untuk menerima konfirmasi password baru.
    final confirmPasswordController = TextEditingController();
    // Kunci untuk menjalankan validasi pada dialog.
    final formKey = GlobalKey<FormState>();
    // Awalnya sembunyikan isi semua kolom password.
    var obscurePasswords = true;

    // Tampilkan dialog untuk memasukkan dan menyimpan password baru.
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          content: SizedBox(
            width: 340,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: Color(0xFFDCFCE7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        color: Color(0xFF157A4F),
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Ubah Password',
                      style: AppTextStyle.headingSmall.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Masukkan password lama dan password baru Anda',
                      textAlign: TextAlign.center,
                      style: AppTextStyle.bodySmall.copyWith(
                        fontSize: 12.5,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _PasswordField(
                      controller: currentPasswordController,
                      label: 'Password saat ini',
                      obscureText: obscurePasswords,
                      onToggleVisibility: () => setDialogState(
                        () => obscurePasswords = !obscurePasswords,
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Password saat ini wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _PasswordField(
                      controller: newPasswordController,
                      label: 'Password baru',
                      obscureText: obscurePasswords,
                      onToggleVisibility: () => setDialogState(
                        () => obscurePasswords = !obscurePasswords,
                      ),
                      validator: (value) {
                        if (value == null || value.length < 6) {
                          return 'Password minimal 6 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _PasswordField(
                      controller: confirmPasswordController,
                      label: 'Konfirmasi password baru',
                      obscureText: obscurePasswords,
                      onToggleVisibility: () => setDialogState(
                        () => obscurePasswords = !obscurePasswords,
                      ),
                      validator: (value) => value != newPasswordController.text
                          ? 'Konfirmasi password tidak sama'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          actions: [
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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF157A4F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
              onPressed: () async {
                // Hentikan proses jika ada kolom yang tidak valid.
                if (!formKey.currentState!.validate()) return;
                // Kirim password saat ini dan password baru ke layanan.
                final res = await _authService.changePassword(
                  currentPassword: currentPasswordController.text,
                  newPassword: newPasswordController.text,
                );
                // Jangan mengakses UI jika konteks dialog sudah tidak aktif.
                if (!context.mounted) return;
                if (res['success'] != true) {
                  // Tampilkan alasan kegagalan dan biarkan dialog tetap terbuka.
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(res['message'] ?? 'Password saat ini tidak sesuai.'),
                    ),
                  );
                  return;
                }
                // Tutup dialog dengan hasil berhasil.
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Simpan',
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

    // Lepaskan controller setelah animasi penutupan dialog selesai.
    Future.delayed(const Duration(milliseconds: 300), () {
      currentPasswordController.dispose();
      newPasswordController.dispose();
      confirmPasswordController.dispose();
    });
    // Tampilkan konfirmasi hanya jika password berhasil diubah.
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diubah.')),
      );
    }
  }

  /// Meminta konfirmasi lalu mengakhiri sesi administrator.
  Future<void> _logout() async {
    // Pastikan pengguna memang ingin keluar dari akun.
    final shouldLogout = await showDialog<bool>(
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
                Icons.logout_rounded,
                color: AppColors.error,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Keluar dari Akun?',
              textAlign: TextAlign.center,
              style: AppTextStyle.headingSmall.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Anda perlu masuk kembali untuk mengakses beranda admin.',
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
                      'Keluar',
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
    // Batalkan jika pengguna menolak atau halaman sudah tidak aktif.
    if (shouldLogout != true || !mounted) return;

    // Hapus sesi aktif dari layanan autentikasi.
    _authService.logout();
    // Kembali ke halaman login dan hapus halaman lama dari riwayat navigasi.
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Ambil data profil terbaru dari layanan autentikasi.
    final profile = _authService.adminProfile;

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
                      'Profil Admin',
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                children: [
                  _ProfileHero(name: profile.namaLengkap),
                  const SizedBox(height: 22),
                  const _SectionHeading('Informasi Admin'),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(
                          label: 'Nama Lengkap',
                          value: profile.namaLengkap,
                        ),
                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        _InfoRow(label: 'Email', value: profile.email),
                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        _InfoRow(label: 'Username', value: profile.username),
                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        _InfoRow(
                          label: 'No. Telepon',
                          value: profile.nomorTelepon,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionHeading('Pengaturan Akun'),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      children: [
                        _SettingRow(
                          icon: Icons.person_outline_rounded,
                          label: 'Ubah Profil',
                          onTap: _editProfile,
                        ),
                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        _SettingRow(
                          icon: Icons.lock_outline_rounded,
                          label: 'Ubah Password',
                          onTap: _changePassword,
                        ),
                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        _SettingRow(
                          icon: Icons.logout_rounded,
                          label: 'Keluar',
                          onTap: _logout,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
            // Tombol utama untuk membuka formulir edit profil.
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _editProfile,
                icon: const Icon(Icons.edit_outlined),
                label: Text(
                  'Edit Profil',
                  style: AppTextStyle.button.copyWith(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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

class _ProfileHero extends StatelessWidget {
  // Nama admin yang ditampilkan pada bagian utama profil.
  final String name;

  // Membuat ringkasan profil dengan nama admin.
  const _ProfileHero({required this.name});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE5E7EB)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFF157A4F).withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_rounded,
            size: 46,
            color: Color(0xFF157A4F),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          name,
          textAlign: TextAlign.center,
          style: AppTextStyle.headingSmall.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Administrator',
            style: AppTextStyle.bodySmall.copyWith(
              fontSize: 12,
              color: const Color(0xFF157A4F),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

// Judul untuk mengelompokkan bagian informasi atau pengaturan.
class _SectionHeading extends StatelessWidget {
  // Teks judul bagian.
  final String title;

  // Membuat judul bagian.
  const _SectionHeading(this.title);

  @override
  // Tampilkan judul dan garis pemisah.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Teks judul dengan penekanan warna tema.
        Text(
          title,
          style: AppTextStyle.headingSmall.copyWith(
            color: AppColors.primaryDark,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 8),
        // Garis pemisah dari konten setelah judul.
        const Divider(height: 1, color: AppColors.primaryLight),
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  // Nama informasi, misalnya Email atau Username.
  final String label;
  // Nilai informasi yang ditampilkan.
  final String value;

  // Membuat baris informasi dengan label dan nilai.
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: AppTextStyle.bodyMedium.copyWith(
            fontSize: 13.5,
            color: const Color(0xFF6B7280),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.bodyMedium.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
        ),
      ],
    ),
  );
}

// Baris pengaturan yang dapat ditekan untuk menjalankan suatu tindakan.
class _SettingRow extends StatelessWidget {
  // Ikon yang menggambarkan tindakan.
  final IconData icon;
  // Nama tindakan yang terlihat.
  final String label;
  // Callback yang dijalankan saat baris ditekan.
  final VoidCallback onTap;

  // Membuat baris tindakan dengan ikon, label, dan callback.
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  // Tampilkan baris yang dapat ditekan dengan ikon navigasi.
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      height: 56,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          // Ikon tindakan.
          Icon(icon, size: 24, color: AppColors.textSecondary),
          const SizedBox(width: 16),
          // Label memenuhi ruang tengah yang tersedia.
          Expanded(child: Text(label, style: AppTextStyle.bodyLarge)),
          // Tanda bahwa baris menjalankan tindakan atau membuka halaman lain.
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    ),
  );
}

// Kolom password dengan validasi dan tombol untuk melihat atau menyembunyikan teks.
class _PasswordField extends StatelessWidget {
  // Controller untuk membaca isi password.
  final TextEditingController controller;
  // Label kolom password.
  final String label;
  // Menentukan apakah karakter password disembunyikan.
  final bool obscureText;
  // Callback untuk mengubah visibilitas password.
  final VoidCallback onToggleVisibility;
  // Fungsi untuk memeriksa nilai password.
  final String? Function(String?) validator;

  // Membuat kolom password dengan pengaturan dan validator.
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.obscureText,
    required this.onToggleVisibility,
    required this.validator,
  });

  @override
  // Tampilkan kolom password beserta tombol visibilitas.
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    obscureText: obscureText,
    validator: validator,
    decoration: InputDecoration(
      // Tampilkan label di dalam dekorasi kolom.
      labelText: label,
      suffixIcon: IconButton(
        // Ubah status terlihat atau tersembunyi.
        onPressed: onToggleVisibility,
        // Sesuaikan ikon dengan status visibilitas password.
        icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

// Dekorasi kartu putih dengan sudut membulat dan bayangan ringan.
BoxDecoration _cardDecoration() => BoxDecoration(
  // Gunakan warna putih dari palet aplikasi.
  color: AppColors.white,
  // Bulatkan sudut kartu.
  borderRadius: BorderRadius.circular(14),
  // Tambahkan bayangan halus di bawah kartu.
  boxShadow: const [
    BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 2)),
  ],
);
