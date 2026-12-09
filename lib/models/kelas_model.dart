// Representasi data kelas yang digunakan di aplikasi.
class KelasItem {
  // ID kelas dari server; null jika belum memiliki ID.
  final int? id;
  // Nama kelas, misalnya 8A.
  final String nama;
  // Tingkat kelas, misalnya 7, 8, atau 9.
  final String tingkat;
  // Nama wali kelas; null jika belum ditentukan.
  final String? waliKelas;
  // Tahun ajaran untuk kelas tersebut.
  final String tahunAjaran;
  // Jumlah siswa yang terdaftar di kelas.
  final int jumlahSiswa;

  // Membuat data kelas dengan nilai wajib dan nilai opsional.
  const KelasItem({
    this.id,
    required this.nama,
    required this.tingkat,
    required this.waliKelas,
    required this.tahunAjaran,
    this.jumlahSiswa = 0,
  });

  /// Membuat model kelas dari data JSON API.
  factory KelasItem.fromJson(Map<String, dynamic> json) {
    return KelasItem(
      // Terima ID dalam bentuk angka atau teks.
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? ''),
      // Baca nama kelas dari salah satu nama properti API yang didukung.
      nama: (json['nama_kelas'] ?? json['name'] ?? '').toString(),
      // Baca tingkat, gunakan tingkat 7 jika API tidak mengirim nilainya.
      tingkat: (json['tingkat'] ?? json['level'] ?? '7').toString(),
      // Ambil wali kelas jika tersedia.
      waliKelas: json['wali_kelas']?.toString(),
      // Ambil tahun ajaran atau gunakan nilai awal aplikasi.
      tahunAjaran: (json['tahun_ajaran'] ?? '2026/2027').toString(),
      // Baca jumlah siswa sebagai angka atau teks, lalu gunakan nol jika kosong.
      jumlahSiswa: json['jumlah_siswa'] is int
          ? json['jumlah_siswa'] as int
          : int.tryParse(json['jumlah_siswa']?.toString() ?? '') ?? 0,
    );
  }

  /// Mengubah model ke format JSON yang digunakan endpoint kelas.
  Map<String, dynamic> toJson() => {
        // Kirim nama kelas dengan nama field yang dikenali API.
        'nama_kelas': nama,
        // Kirim tingkat sebagai angka; gunakan 7 jika nilainya bukan angka.
        'tingkat': int.tryParse(tingkat) ?? 7,
        // Kirim wali kelas hanya jika sudah ditentukan.
        if (waliKelas != null && waliKelas!.isNotEmpty) 'wali_kelas': waliKelas,
      };
}