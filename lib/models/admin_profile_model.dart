// Data profil administrator yang ditampilkan dan diperbarui di aplikasi.
class AdminProfile {
  // Nama lengkap administrator.
  final String namaLengkap;
  // Alamat email akun administrator.
  final String email;
  // Username untuk masuk ke akun.
  final String username;
  // Nomor telepon administrator.
  final String nomorTelepon;

  // Membuat profil dengan seluruh informasi wajib.
  const AdminProfile({
    required this.namaLengkap,
    required this.email,
    required this.username,
    required this.nomorTelepon,
  });
}
