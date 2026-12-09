import '../models/admin_profile_model.dart'; // Model data profil administrator.
import 'api_client.dart'; // Klien komunikasi ke endpoint autentikasi.
import 'token_store.dart'; // Penyimpanan token sesi pada perangkat.

// Mengelola autentikasi, sesi, dan informasi profil pengguna.
class AuthService {
  // Cegah pembuatan instance layanan dari luar kelas.
  AuthService._();

  // Gunakan satu instance autentikasi selama aplikasi berjalan.
  static final AuthService instance = AuthService._();

  // Akun demo administrator untuk alur lokal.
  final _adminAccount = _DemoAccount(
    email: 'admin@madrasahku.sch.id',
    username: 'admin_madrasah',
    password: 'admin123',
    role: 'admin',
    namaLengkap: 'Admin Madrasah',
    nomorTelepon: '08xxxxxxxxxx',
  );

  // Akun demo peran lain yang dapat digunakan pada alur lokal.
  final List<_DemoAccount> _otherAccounts = [
    _DemoAccount(
      email: 'guru@madrasahku.sch.id',
      username: 'guru',
      password: 'guru123',
      role: 'guru',
      namaLengkap: 'Guru Madrasah',
      nomorTelepon: '',
    ),
    _DemoAccount(
      email: 'siswa@madrasahku.sch.id',
      username: 'siswa',
      password: 'siswa123',
      role: 'siswa',
      namaLengkap: 'Siswa Madrasah',
      nomorTelepon: '',
    ),
  ];

  // Akun demo yang sedang aktif, jika sesi berjalan dalam mode demo.
  _DemoAccount? _currentAccount;

  // Informasi pengguna aktif yang diperoleh dari API.
  String? _currentUserRole;
  String? _currentUserName;
  String? _currentUserEmail;
  String? _currentUsername;
  String? _currentUserPhone;

  // Identitas kelas siswa yang diperoleh dari endpoint profil.
  int? _currentStudentClassId;
  String? _currentStudentClassName;
  // Data profil tambahan dari API.
  Map<String, dynamic> _currentProfile = {};
  // Pesan kegagalan login terakhir untuk ditampilkan pada UI.
  String? lastLoginError;

  // Gunakan role API atau, bila tidak ada, role akun demo aktif.
  String? get currentRole => _currentUserRole ?? _currentAccount?.role;
  // Kembalikan nama guru hanya jika pengguna aktif berperan sebagai guru.
  String? get currentTeacherName =>
      currentRole == 'guru' ? (_currentUserName ?? 'Guru Madrasah') : null;
  // Kembalikan nama siswa hanya jika pengguna aktif berperan sebagai siswa.
  String? get currentStudentName =>
      currentRole == 'siswa' ? (_currentUserName ?? 'Siswa Madrasah') : null;
  // Email pengguna aktif atau teks kosong jika belum tersedia.
  String get currentEmail => _currentUserEmail ?? '';
  // Ambil NIP atau NUptk dari data profil jika tersedia.
  String get currentNip =>
      (_currentProfile['nip'] ?? _currentProfile['nuptk'] ?? '').toString();
  // Ambil bidang studi pengguna dari data profil.
  String get currentSubjectSpecialty =>
      (_currentProfile['bidang_studi'] ?? '').toString();
  // Ambil alamat pengguna dari data profil.
  String get currentAddress => (_currentProfile['alamat'] ?? '').toString();
  // Ambil nama kelas wali dari data profil.
  String get currentHomeroomClass =>
      (_currentProfile['wali_kelas'] ?? '').toString();
  // Ambil NISN atau NIS dari data profil.
  String get currentNisn =>
      (_currentProfile['nisn'] ?? _currentProfile['nis'] ?? '').toString();
  // Ambil wali kelas dari data profil.
  String get currentWaliKelas =>
      (_currentProfile['wali_kelas'] ?? '').toString();

  // ID dan nama kelas siswa dari profil server.
  int? get currentStudentClassId => _currentStudentClassId;
  String? get currentStudentClassName => _currentStudentClassName;

  // Bentuk model profil admin dari data aktif atau nilai demo bawaan.
  AdminProfile get adminProfile => AdminProfile(
    namaLengkap: _currentUserName ?? _adminAccount.namaLengkap,
    email: _currentUserEmail ?? _adminAccount.email,
    username: _currentUsername ?? _adminAccount.username,
    nomorTelepon: _currentUserPhone ?? _adminAccount.nomorTelepon,
  );

  /// Login langsung ke REST API live /auth/login
  Future<bool> login(String identifier, String password) async {
    // Bersihkan pesan kegagalan dari percobaan sebelumnya.
    lastLoginError = null;
    try {
      // Kirim identitas dan password ke endpoint login.
      final res = await ApiClient.instance.post(
        '/auth/login',
        body: {
          'identifier': identifier.trim(),
          'password': password,
          'device_name': 'Aplikasi Madrasahku Mobile',
          'platform': 'android',
        },
      );

      if (res.success && res.data != null) {
        // Ambil token sesi dan data pengguna dari respons server.
        final tokens = res.data['tokens'];
        final userData = res.data['user'];

        if (tokens != null) {
          // Baca access token dan refresh token dari respons.
          final acc = (tokens['access_token'] ?? '').toString();
          final ref = (tokens['refresh_token'] ?? '').toString();
          ApiClient.instance.setTokens(accessToken: acc, refreshToken: ref);
          try {
            // Simpan token agar sesi dapat dipulihkan saat aplikasi dibuka lagi.
            await TokenStore.save(acc, ref);
          } catch (_) {}
        }

        if (userData != null) {
          // Simpan identitas dasar untuk kebutuhan halaman aplikasi.
          _currentUserRole = (userData['role'] ?? '').toString().toLowerCase();
          _currentUserName = userData['name'] ?? '';
          _currentUserEmail = userData['email'] ?? '';
          _currentUsername = userData['username'] ?? '';
        }

        // Lengkapi data pengguna dengan profil dari endpoint /me.
        await fetchMe();
        return true;
      }

      // Bedakan kegagalan jaringan dari kredensial yang ditolak server.
      if (res.statusCode == 0) {
        lastLoginError =
            'Koneksi ke server lambat atau terputus. Periksa internet lalu coba lagi.';
      } else {
        lastLoginError =
            res.errorMessage ?? 'Username/email atau password salah.';
      }
      // Laporkan login gagal kepada pemanggil.
      return false;
    } catch (_) {
      // Simpan pesan umum jika permintaan login gagal diproses.
      lastLoginError =
          'Tidak dapat terhubung ke server. Periksa internet Anda.';
      return false;
    }
  }

  /// Ambil profil detail user login dari API `GET /me`.
  /// Dipanggil saat login selesai dan saat halaman profil dibuka agar data terbaru tampil.
  Future<bool> fetchMe() async {
    try {
      // Minta detail pengguna yang sedang login.
      final res = await ApiClient.instance.get('/me');
      if (res.success && res.data != null && res.data['user'] != null) {
        // Ambil objek pengguna dari respons.
        final u = res.data['user'];
        // Perbarui identitas dasar, pertahankan nilai lama jika respons kosong.
        _currentUserRole = (u['role'] ?? _currentUserRole ?? '')
            .toString()
            .toLowerCase();
        _currentUserName = u['name'] ?? _currentUserName;
        _currentUserEmail = u['email'] ?? _currentUserEmail;
        _currentUsername = u['username'] ?? _currentUsername;
        if (u['profile'] is Map) {
          // Salin profil agar dapat dibaca sebagai map bertipe.
          _currentProfile = Map<String, dynamic>.from(u['profile'] as Map);
          // Nomor telepon dapat memakai salah satu nama kolom API.
          _currentUserPhone =
              _currentProfile['phone']?.toString() ??
              _currentProfile['no_hp']?.toString();
        } else {
          // Kosongkan data profil jika server tidak memberikan objek profil.
          _currentProfile = {};
        }

        // Ambil informasi kelas tambahan jika pengguna berperan sebagai siswa.
        if (_currentUserRole == 'siswa' && _currentProfile.isNotEmpty) {
          // ID kelas dapat dikirim sebagai angka atau teks.
          final rawClassId =
              _currentProfile['kelas_id'] ?? _currentProfile['class_id'];
          _currentStudentClassId = rawClassId is int
              ? rawClassId
              : int.tryParse(rawClassId?.toString() ?? '');
          // Nama kelas dapat memakai salah satu nama field yang didukung API.
          _currentStudentClassName =
              (_currentProfile['kelas'] ??
                      _currentProfile['class_name'] ??
                      _currentProfile['nama_kelas'] ??
                      '')
                  .toString();
        }
        // Tandai bahwa profil berhasil dimuat.
        return true;
      }
    } catch (_) {}
    // Beri hasil gagal jika permintaan atau pembacaan profil tidak berhasil.
    return false;
  }

  /// Kirim perubahan profil ke API `PUT /me`.
  /// Dipanggil dari `ProfilGuruPage._editProfil()` setelah form edit divalidasi.
  /// Catatan: saat ini pemanggilan dari profil guru mengirim email & alamat.
  Future<bool> updateProfile({
    String? name,
    String? username,
    String? email,
    String? alamat,
    String? noHp,
  }) async {
    try {
      // Kirim hanya field yang diberikan dan tidak kosong.
      final res = await ApiClient.instance.put(
        '/me',
        body: {
          if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
          if (username != null && username.trim().isNotEmpty)
            'username': username.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          if (alamat != null && alamat.trim().isNotEmpty)
            'alamat': alamat.trim(),
          if (noHp != null && noHp.trim().isNotEmpty) 'no_hp': noHp.trim(),
        },
      );
      if (res.success && res.data != null && res.data['user'] != null) {
        // Ambil pengguna yang sudah diperbarui dari respons.
        final u = res.data['user'];
        // Perbarui identitas lokal dari nilai balasan server.
        _currentUserName = u['name'] ?? _currentUserName;
        _currentUserEmail = u['email'] ?? _currentUserEmail;
        _currentUsername = u['username'] ?? _currentUsername;
        if (noHp != null && noHp.trim().isNotEmpty) {
          // Simpan nomor telepon yang dikirim jika nilainya tidak kosong.
          _currentUserPhone = noHp.trim();
        }
        if (u['profile'] is Map) {
          // Perbarui cache profil tambahan jika server mengirimkannya.
          _currentProfile = Map<String, dynamic>.from(u['profile'] as Map);
        }
        // Tandai perubahan profil berhasil.
        return true;
      }
    } catch (_) {}
    // Beri hasil gagal jika server tidak mengonfirmasi perubahan.
    return false;
  }

  /// Meminta server mengirim instruksi pemulihan password.
  Future<Map<String, dynamic>> forgotPassword(String identifier) async {
    // Kirim email atau identitas yang dimasukkan pengguna.
    final res = await ApiClient.instance.post(
      '/auth/forgot-password',
      body: {'email': identifier.trim()},
    );
    // Kembalikan status dan pesan yang dapat langsung digunakan UI.
    return {
      'success': res.success,
      'message': res.success
          ? (res.data is Map && res.data['message'] != null
                ? res.data['message'].toString()
                : 'Permintaan reset password berhasil dikirim.')
          : (res.errorMessage ?? 'Gagal memproses permintaan reset password.'),
    };
  }

  /// Memulai sesi demo lokal untuk peran yang dipilih.
  void startDemoSession(String role) {
    // Simpan peran agar getter profil membaca akun demo yang sesuai.
    _currentUserRole = role;
    if (role == 'admin') {
      // Gunakan akun demo admin untuk peran administrator.
      _currentAccount = _adminAccount;
      _currentUserName = _adminAccount.namaLengkap;
      return;
    }

    // Cari akun demo yang cocok untuk peran guru atau siswa.
    for (final account in _otherAccounts) {
      if (account.role == role) {
        _currentAccount = account;
        _currentUserName = account.namaLengkap;
        return;
      }
    }

    // Kosongkan akun demo jika peran tidak dikenal.
    _currentAccount = null;
  }

  /// Memvalidasi lalu memperbarui data akun admin pada sesi demo.
  bool updateAdminProfile(AdminProfile profile) {
    // Hanya izinkan pembaruan jika pengguna aktif adalah admin.
    if (currentRole != 'admin') return false;

    // Normalisasi email dan username untuk pemeriksaan duplikat.
    final email = profile.email.trim().toLowerCase();
    final username = profile.username.trim().toLowerCase();
    final hasDuplicate = _otherAccounts.any(
      (account) =>
          account.email.toLowerCase() == email ||
          account.username.toLowerCase() == username ||
          account.username.toLowerCase() == email ||
          account.email.toLowerCase() == username,
    );
    // Tolak data yang bertabrakan dengan akun demo lain.
    if (hasDuplicate) return false;

    // Perbarui data akun demo setelah lolos pemeriksaan.
    _adminAccount
      ..email = email
      ..username = username
      ..namaLengkap = profile.namaLengkap.trim()
      ..nomorTelepon = profile.nomorTelepon.trim();

    // Sinkronkan nilai yang dibaca getter dengan akun terbaru.
    _currentUserName = profile.namaLengkap.trim();
    _currentUserEmail = email;
    _currentUsername = username;
    _currentUserPhone = profile.nomorTelepon.trim();
    return true;
  }

  /// Mengganti password akun admin pada sesi demo.
  bool changeAdminPassword({
    required String currentPassword,
    required String newPassword,
  }) {
    // Pastikan akun aktif adalah admin dan password saat ini benar.
    if (_currentAccount != _adminAccount ||
        _adminAccount.password != currentPassword) {
      return false;
    }
    // Simpan password baru setelah verifikasi berhasil.
    _adminAccount.password = newPassword;
    return true;
  }

  /// Pulihkan sesi login tersimpan saat aplikasi dibuka (auto-login)
  Future<String?> restoreSession() async {
    try {
      // Muat token yang sebelumnya disimpan pada perangkat.
      await TokenStore.load();
      final acc = TokenStore.access;
      final ref = TokenStore.refresh;
      // Tidak ada sesi tersimpan jika access token tidak tersedia.
      if (acc == null || acc.isEmpty) return null;
      // Pasang token sebelum meminta profil pengguna.
      ApiClient.instance.setTokens(accessToken: acc, refreshToken: ref);
      // Verifikasi sesi dengan mengambil profil dari server.
      final ok = await fetchMe();
      if (ok && _currentUserRole != null && _currentUserRole!.isNotEmpty) {
        // Kembalikan peran untuk menentukan halaman awal pengguna.
        return _currentUserRole;
      }
      // Hapus token yang tidak dapat dipakai untuk memulihkan sesi.
      await TokenStore.clear();
      ApiClient.instance.clearTokens();
    } catch (_) {}
    // Kembalikan null jika sesi tidak berhasil dipulihkan.
    return null;
  }

  /// Ubah password akun login via `POST /auth/change-password`.
  /// Dipanggil dari dialog "Ubah Password" di `ProfilGuruPage`.
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    // Kirim password saat ini dan password baru ke server.
    final res = await ApiClient.instance.post(
      '/auth/change-password',
      body: {'current_password': currentPassword, 'new_password': newPassword},
    );
    // Kembalikan status beserta pesan untuk ditampilkan oleh UI.
    return {
      'success': res.success,
      'message': res.success
          ? 'Password berhasil diubah.'
          : (res.errorMessage ?? 'Gagal mengubah password.'),
    };
  }

  /// Mengakhiri sesi server dan membersihkan data autentikasi lokal.
  Future<void> logout() async {
    try {
      // Beri tahu server bahwa pengguna sedang keluar jika token tersedia.
      if (ApiClient.instance.accessToken != null) {
        await ApiClient.instance.post('/auth/logout');
      }
    } catch (_) {}
    try {
      // Hapus token tersimpan dari perangkat.
      await TokenStore.clear();
    } catch (_) {}
    // Hapus semua informasi pengguna dari sesi aktif.
    _currentAccount = null;
    _currentUserRole = null;
    _currentUserName = null;
    _currentUserEmail = null;
    _currentUsername = null;
    _currentUserPhone = null;
    // Hapus token dari klien API.
    ApiClient.instance.clearTokens();
  }
}

// Data akun sederhana untuk mendukung sesi demo lokal.
class _DemoAccount {
  // Email akun demo.
  String email;
  // Username akun demo.
  String username;
  // Password akun demo.
  String password;
  // Peran akun demo.
  final String role;
  // Nama lengkap pemilik akun demo.
  String namaLengkap;
  // Nomor telepon pemilik akun demo.
  String nomorTelepon;

  // Membuat akun demo dengan data wajib.
  _DemoAccount({
    required this.email,
    required this.username,
    required this.password,
    required this.role,
    required this.namaLengkap,
    required this.nomorTelepon,
  });
}
