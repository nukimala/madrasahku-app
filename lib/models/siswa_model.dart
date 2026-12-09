/// Model data Siswa yang merepresentasikan satu record siswa dari/ke REST API.
class SiswaItem {
  // ID unik siswa di database (bernilai null sebelum disimpan ke server).
  final int? id;
  // Nama lengkap siswa.
  final String nama;
  // Nomor Induk Siswa (NIS).
  final String nis;
  // Nomor Induk Siswa Nasional (NISN).
  final String nisn;
  // ID relasi ke tabel kelas di database.
  final int? kelasId;
  // Nama kelas tempat siswa terdaftar (contoh: "7A", "8B").
  final String kelas;
  // Jenis kelamin siswa ("Laki-laki" atau "Perempuan").
  final String jenisKelamin;
  // Kota/tempat lahir siswa.
  final String tempatLahir;
  // Tanggal lahir siswa (disimpan sebagai String format dd/MM/yyyy atau format API).
  final String tanggalLahir;
  // Nama orang tua/wali siswa.
  final String namaWali;
  // Nomor telepon orang tua/wali.
  final String noHpWali;
  // Alamat rumah siswa.
  final String alamat;
  // Status keaktifan siswa (true = Aktif, false = Nonaktif).
  final bool aktif;

  const SiswaItem({
    this.id,
    required this.nama,
    required this.kelas,
    this.nis = '',
    this.nisn = '',
    this.kelasId,
    this.jenisKelamin = 'Laki-laki',
    this.tempatLahir = '',
    this.tanggalLahir = '',
    this.namaWali = '',
    this.noHpWali = '',
    this.alamat = '',
    this.aktif = true,
  });

  /// Mengubah Map JSON dari respons API menjadi objek [SiswaItem].
  factory SiswaItem.fromJson(Map<String, dynamic> j) {
    // Baca data identitas dasar dengan beberapa alternatif nama key dari API.
    final namaVal = (j['nama_lengkap'] ?? j['nama'] ?? '').toString();
    final nisVal = (j['nis'] ?? '').toString();
    final nisnVal = (j['nisn'] ?? '').toString();
    final kelasVal = (j['kelas'] ?? j['nama_kelas'] ?? j['class_name'] ?? '').toString();

    // Parsing kelas_id menjadi int jika tersedia.
    final rawKelasId = j['kelas_id'] ?? j['class_id'];
    final kelasIdVal = rawKelasId is int ? rawKelasId : int.tryParse(rawKelasId?.toString() ?? '');

    // Normalisasi format jenis kelamin ('P' / 'Perempuan' -> 'Perempuan', selain itu 'Laki-laki').
    final rawGender = (j['jenis_kelamin'] ?? j['gender'] ?? '').toString();
    String genderVal = 'Laki-laki';
    if (rawGender.toUpperCase() == 'P' || rawGender.toLowerCase().contains('perempuan')) {
      genderVal = 'Perempuan';
    }

    final tempatVal = (j['tempat_lahir'] ?? j['birth_place'] ?? '').toString();
    final tglVal = (j['tanggal_lahir'] ?? j['birth_date'] ?? '').toString();
    final waliVal = (j['nama_wali'] ?? j['guardian_name'] ?? '').toString();
    final noHpWaliVal = (j['no_hp_wali'] ?? j['guardian_phone'] ?? '').toString();
    final alamatVal = (j['alamat'] ?? j['address'] ?? '').toString();

    // Status aktif bernilai true secara default bila field tidak dikirim server.
    final activeVal = j['is_active'] ?? j['aktif'];
    final bool isActive = activeVal == 1 || activeVal == true || activeVal == '1' || activeVal == null;

    return SiswaItem(
      id: j['id'] is int ? j['id'] as int : int.tryParse(j['id']?.toString() ?? ''),
      nama: namaVal,
      nis: nisVal,
      nisn: nisnVal,
      kelasId: kelasIdVal,
      kelas: kelasVal,
      jenisKelamin: genderVal,
      tempatLahir: tempatVal,
      tanggalLahir: tglVal,
      namaWali: waliVal,
      noHpWali: noHpWaliVal,
      alamat: alamatVal,
      aktif: isActive,
    );
  }

  /// Mengubah objek [SiswaItem] menjadi Map JSON untuk dikirim ke API saat tambah/update siswa.
  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'nama_lengkap': nama,
        'nama': nama,
        'nis': nis,
        'nisn': nisn,
        if (kelasId != null) 'kelas_id': kelasId,
        'kelas': kelas,
        'jenis_kelamin': jenisKelamin,
        // Kirim juga kode singkat 'P'/'L' pada key 'gender' agar sesuai kolom database.
        'gender': jenisKelamin.toLowerCase().contains('perempuan') ? 'P' : 'L',
        'tempat_lahir': tempatLahir,
        'tanggal_lahir': tanggalLahir,
        'nama_wali': namaWali,
        'no_hp_wali': noHpWali,
        'alamat': alamat,
        'is_active': aktif ? 1 : 0,
      };

  /// Membuat salinan objek [SiswaItem] dengan field tertentu yang diubah.
  SiswaItem copyWith({
    int? id,
    String? nama,
    String? nis,
    String? nisn,
    int? kelasId,
    String? kelas,
    String? jenisKelamin,
    String? tempatLahir,
    String? tanggalLahir,
    String? namaWali,
    String? noHpWali,
    String? alamat,
    bool? aktif,
  }) {
    return SiswaItem(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      nis: nis ?? this.nis,
      nisn: nisn ?? this.nisn,
      kelasId: kelasId ?? this.kelasId,
      kelas: kelas ?? this.kelas,
      jenisKelamin: jenisKelamin ?? this.jenisKelamin,
      tempatLahir: tempatLahir ?? this.tempatLahir,
      tanggalLahir: tanggalLahir ?? this.tanggalLahir,
      namaWali: namaWali ?? this.namaWali,
      noHpWali: noHpWali ?? this.noHpWali,
      alamat: alamat ?? this.alamat,
      aktif: aktif ?? this.aktif,
    );
  }
}
