import 'package:flutter/material.dart'; // Komponen dasar UI Flutter (Scaffold, TextField, ElevatedButton, dll).
import '../admin/admin_home_page.dart'; // Halaman beranda khusus role Admin setelah berhasil login.
import '../siswa/siswa_home_page.dart'; // Halaman beranda khusus role Siswa setelah berhasil login.
import '../guru/guru_home_page.dart'; // Halaman beranda khusus role Guru setelah berhasil login.
import '../../services/auth_service.dart'; // Layanan autentikasi yang terhubung ke REST API /auth/login.
import 'reset_password_page.dart'; // Halaman lupa/reset password saat pengguna tidak ingat kata sandi.

/// Halaman Login utama aplikasi Madrasahku untuk semua role (Admin, Guru, Siswa).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

/// Menyimpan state input form, status visibilitas password, proses loading, dan alur login.
class _LoginPageState extends State<LoginPage> {
  // Controller untuk mengambil teks username/email yang diketik pengguna.
  final _emailController = TextEditingController();
  // Controller untuk mengambil teks password yang diketik pengguna.
  final _passwordController = TextEditingController();

  // Menentukan apakah teks password disembunyikan (true) atau ditampilkan (false).
  bool _obscurePassword = true;
  // Menandakan proses request login ke server sedang berlangsung agar tombol tidak ditekan ganda.
  bool _isLoading = false;

  /// Menampilkan pesan singkat (error atau info) menggunakan SnackBar di bagian bawah layar.
  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Memvalidasi input, memanggil API login, lalu mengarahkan pengguna ke halaman sesuai role-nya.
  Future<void> _login() async {
    // Ambil input email/username lalu rapikan spasi dan ubah ke huruf kecil agar konsisten.
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    // Validasi awal di sisi client: pastikan kedua kolom tidak kosong sebelum kirim ke server.
    if (email.isEmpty || password.isEmpty) {
      _showMessage('Username/email dan password wajib diisi.');
      return;
    }

    // Aktifkan indikator loading di tombol Masuk.
    setState(() => _isLoading = true);

    // Beri jeda singkat untuk transisi UX sebelum memanggil service.
    await Future.delayed(const Duration(milliseconds: 400));

    // Pastikan widget masih terpasang di widget tree sebelum akses context atau state.
    if (!mounted) return;

    // Panggil singleton AuthService untuk mengirim kredensial ke endpoint /auth/login.
    final authService = AuthService.instance;
    final success = await authService.login(email, password);
    if (!mounted) return;

    // Jika login gagal (password salah / akun tidak ditemukan / jaringan bermasalah), hentikan loading dan tampilkan error.
    if (!success) {
      setState(() => _isLoading = false);
      _showMessage(
        authService.lastLoginError ?? 'Username/email atau password salah.',
      );
      return;
    }

    if (!mounted) return;

    // Login berhasil: matikan loading sebelum berpindah halaman.
    setState(() => _isLoading = false);

    // Arahkan ke dashboard berbeda berdasarkan role akun yang dikembalikan oleh backend.
    // Menggunakan pushReplacement agar pengguna tidak bisa menekan tombol Back kembali ke halaman login.
    switch (authService.currentRole) {
      case 'admin':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminHomePage()),
        );
        break;

      case 'guru':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const GuruHomePage()),
        );
        break;

      case 'siswa':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SiswaHomePage()),
        );
        break;
    }
  }

  @override
  void dispose() {
    // Bebaskan resource controller saat halaman ditutup untuk mencegah kebocoran memori (memory leak).
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF157A4F);
    const muted = Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: Column(
              children: [
                // Header gradien hijau melengkung dengan logo
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF157A4F), Color(0xFF22A06B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 34),
                      child: Column(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/image/LOGO_MTS.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.school_rounded,
                                  size: 56,
                                  color: green,
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'MadrasahKu',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'MTs Al-Huda Gondang',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A000000),
                              blurRadius: 14,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Selamat Datang',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                            const SizedBox(height: 6),

                        const Text(
                          'Masuk Ke Akun Anda Untuk Melanjutkan\n'
                          'Ke Aplikasi Madrasahku',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            color: muted,
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Kolom input username atau email
                        _buildInput(
                          controller: _emailController,
                          hint: 'Username / Email',
                          icon: Icons.person_outline,
                        ),

                        const SizedBox(height: 22),

                        // Kolom input password dengan tombol ikon mata (tampil/sembunyikan password)
                        _buildInput(
                          controller: _passwordController,
                          hint: 'Password',
                          icon: Icons.lock_outline,
                          obscure: _obscurePassword,
                          suffix: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.grey,
                              size: 20,
                            ),
                          ),
                          // Tekan Enter/Done di keyboard langsung memicu proses login.
                          onSubmitted: (_) => _login(),
                        ),

                        // Tautan menuju halaman Reset Password
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const ResetPasswordPage(),
                                ),
                              );
                            },
                            child: const Text(
                              'Lupa Password?',
                              style: TextStyle(
                                color: green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Tombol Masuk (nonaktif saat _isLoading bernilai true)
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: Colors.white,
                              elevation: 5,
                              shadowColor: Colors.black26,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(17),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Masuk',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Informasi pendaftaran akun (akun dikelola oleh Admin)
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            const Text(
                              'Belum Punya Akun? ',
                              style: TextStyle(
                                fontSize: 13,
                                color: muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                _showMessage(
                                  'Pendaftaran akun akan dibuat '
                                  'setelah sistem akun siap.',
                                );
                              },
                              child: const Text(
                                'Daftar Sekarang',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),

                      ],
                    ),
                  ),
                ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Helper widget untuk membuat kotak input (email & password) dengan bayangan lembut dan border fokus hijau.
  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    ValueChanged<String>? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 13,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF8A9B91), fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFFCACACA), size: 21),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 19,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: Color(0xFF219653), width: 1.2),
          ),
        ),
      ),
    );
  }
}
