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
          title: Text('Ubah Password', style: AppTextStyle.headingSmall),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Minta password saat ini sebagai verifikasi akun.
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
                  const SizedBox(height: 16),
                  // Minta password baru dan pastikan panjangnya mencukupi.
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
                  const SizedBox(height: 16),
                  // Pastikan konfirmasi sama dengan password baru.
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
          actions: [
            // Tutup dialog tanpa menyimpan perubahan.
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            // Validasi lalu kirim password baru ke layanan autentikasi.
            ElevatedButton(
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
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    // Lepaskan controller setelah dialog ditutup.
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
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
        title: Text('Keluar dari akun?', style: AppTextStyle.headingSmall),
        content: Text(
          'Kamu perlu masuk kembali untuk mengakses beranda admin.',
          style: AppTextStyle.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Keluar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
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

    // Kerangka halaman profil dengan warna latar tema.
    return Scaffold(
      backgroundColor: AppColors.background,
      // Bilah atas berisi tombol kembali dan judul halaman.
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: 64,
        leading: IconButton(
          // Tampilkan ikon untuk kembali ke halaman sebelumnya.
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.textPrimary,
            size: 28,
          ),
          // Tutup halaman profil.
          onPressed: () => Navigator.pop(context),
        ),
        // Tampilkan judul halaman.
        title: Text(
          'Profil',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 20),
        ),
      ),
      // Hindari area sistem dan sediakan daftar yang dapat digulir.
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            // Tampilkan ringkasan profil administrator.
            _ProfileHero(name: profile.namaLengkap),
            const SizedBox(height: 28),
            // Kelompokkan informasi identitas admin.
            const _SectionHeading('Informasi Admin'),
            // Tampilkan nilai profil yang tersedia.
            _InfoRow(label: 'Nama Lengkap', value: profile.namaLengkap),
            _InfoRow(label: 'Email', value: profile.email),
            _InfoRow(label: 'Username', value: profile.username),
            _InfoRow(label: 'No. Telepon', value: profile.nomorTelepon),
            const SizedBox(height: 28),
            // Kelompokkan tindakan pengaturan akun.
            const _SectionHeading('Pengaturan Akun'),
            // Buka formulir untuk mengubah data profil.
            _SettingRow(
              icon: Icons.person_outline,
              label: 'Ubah Profil',
              onTap: _editProfile,
            ),
            // Buka dialog untuk mengganti password.
            _SettingRow(
              icon: Icons.lock_outline,
              label: 'Ubah Password',
              onTap: _changePassword,
            ),
            // Konfirmasi dan akhiri sesi admin.
            _SettingRow(icon: Icons.logout, label: 'Keluar', onTap: _logout),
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
    );
  }
}

class _ProfileHero extends StatelessWidget {
  // Nama admin yang ditampilkan pada bagian utama profil.
  final String name;

  // Membuat ringkasan profil dengan nama admin.
  const _ProfileHero({required this.name});

  @override
  // Tampilkan ikon profil, nama, dan peran admin.
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 28),
    decoration: _cardDecoration(),
    child: Column(
      children: [
        // Avatar ikon sederhana untuk profil admin.
        Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(
            color: Color(0xFFE5E7EB),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.person, size: 68, color: Color(0xFF777777)),
        ),
        const SizedBox(height: 12),
        // Tampilkan nama lengkap admin.
        Text(name, style: AppTextStyle.headingSmall.copyWith(fontSize: 20)),
        const SizedBox(height: 4),
        // Tampilkan peran akun.
        Text(
          'Administrator',
          style: AppTextStyle.bodyLarge.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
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
  // Susun label di kiri dan nilai rata kanan.
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Beri ruang untuk label informasi.
        Expanded(
          child: Text(
            label,
            style: AppTextStyle.bodyLarge.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Tampilkan nilai di sisi kanan dan izinkan teks membungkus.
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyle.bodyLarge,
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
