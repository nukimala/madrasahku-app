/// Model data Guru yang merepresentasikan satu record guru dari/ke REST API.
class GuruItem {
  // ID unik guru di database (bernilai null saat data baru dibuat sebelum disimpan ke server).
  final int? id;
  // Nama lengkap guru.
  final String nama;
  // Nomor Induk Pegawai (NIP) atau NUPTK guru.
  final String nipNuptk;
  // Mata pelajaran / bidang studi yang diampu oleh guru.
  final String mapel;
  // Alamat email guru (digunakan untuk akun & kontak).
  final String email;
  // Nomor telepon / WhatsApp guru.
  final String telepon;
  // Jenis kelamin ('L' atau 'P').
  final String gender;
  // Alamat tempat tinggal guru.
  final String alamat;
  // Status keaktifan guru (true = Aktif, false = Nonaktif).
  final bool aktif;

  const GuruItem({
    this.id,
    required this.nama,
    required this.mapel,
    this.nipNuptk = '',
    this.email = '',
    this.telepon = '',
    this.gender = 'L',
    this.alamat = '',
    this.aktif = true,
  });

  /// Mengubah data JSON dari respons API menjadi objek [GuruItem].
  /// Mendukung beberapa variasi nama key field agar kompatibel dengan format backend.
  factory GuruItem.fromJson(Map<String, dynamic> j) {
    // Ambil NIP atau NUPTK sebagai fallback jika nip_nuptk tidak tersedia langsung.
    final nip = (j['nip'] ?? '').toString();
    final nuptk = (j['nuptk'] ?? '').toString();
    final nipNuptk = (j['nip_nuptk'] ?? (nip.isNotEmpty ? nip : nuptk)).toString();

    // Baca field teks dengan beberapa alternatif nama kolom dari API.
    final namaVal = (j['nama_lengkap'] ?? j['nama'] ?? '').toString();
    final mapelVal = (j['bidang_studi'] ?? j['subject_specialty'] ?? j['mapel'] ?? '').toString();
    final telpVal = (j['no_hp'] ?? j['phone'] ?? j['telepon'] ?? '').toString();
    final emailVal = (j['email'] ?? '').toString();
    final genderVal = (j['gender'] ?? j['jenis_kelamin'] ?? 'L').toString();
    final alamatVal = (j['alamat'] ?? j['address'] ?? '').toString();

    // Konversi nilai is_active (bisa berupa int 1, bool true, atau string '1') ke boolean.
    final activeVal = j['is_active'];
    final bool isActive = activeVal == 1 || activeVal == true || activeVal == '1';

    return GuruItem(
      // Pastikan ID dikonversi aman menjadi int meskipun server mengirim dalam bentuk string.
      id: j['id'] is int ? j['id'] as int : int.tryParse(j['id']?.toString() ?? ''),
      nama: namaVal,
      nipNuptk: nipNuptk,
      mapel: mapelVal,
      email: emailVal,
      telepon: telpVal,
      gender: genderVal,
      alamat: alamatVal,
      aktif: isActive,
    );
  }

  /// Mengubah objek [GuruItem] menjadi Map JSON untuk dikirim ke API saat tambah/edit data.
  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'nama_lengkap': nama,
        'nama': nama,
        // Kirim null jika NIP/NUPTK kosong agar tidak melanggar validasi unik di database.
        'nip': nipNuptk.isEmpty ? null : nipNuptk,
        'bidang_studi': mapel,
        'mapel': mapel,
        'email': email,
        'no_hp': telepon,
        'telepon': telepon,
        'gender': gender,
        'alamat': alamat,
        // Konversi status boolean kembali ke format integer 1/0 sesuai ekspektasi backend.
        'is_active': aktif ? 1 : 0,
      };

  /// Membuat salinan objek [GuruItem] dengan sebagian field yang diperbarui (immutability).
  GuruItem copyWith({
    int? id,
    String? nama,
    String? nipNuptk,
    String? mapel,
    String? email,
    String? telepon,
    String? gender,
    String? alamat,
    bool? aktif,
  }) {
    return GuruItem(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      nipNuptk: nipNuptk ?? this.nipNuptk,
      mapel: mapel ?? this.mapel,
      email: email ?? this.email,
      telepon: telepon ?? this.telepon,
      gender: gender ?? this.gender,
      alamat: alamat ?? this.alamat,
      aktif: aktif ?? this.aktif,
    );
  }
}
