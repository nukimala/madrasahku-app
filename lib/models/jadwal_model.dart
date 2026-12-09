// Semester yang tersedia untuk jadwal pelajaran.
enum Semester {
  // Semester pertama tahun ajaran.
  ganjil('Ganjil'),
  // Semester kedua tahun ajaran.
  genap('Genap');

  // Label semester untuk ditampilkan di antarmuka.
  final String label;

  // Pasangkan nilai semester dengan label tampilannya.
  const Semester(this.label);
}

// Hari sekolah yang dapat dipilih untuk jadwal.
enum HariSekolah {
  // Label hari untuk antarmuka.
  senin('Senin'),
  selasa('Selasa'),
  rabu('Rabu'),
  kamis('Kamis'),
  jumat('Jumat'),
  sabtu('Sabtu');

  // Nama hari yang mudah dibaca pengguna.
  final String label;

  // Pasangkan nilai hari dengan label tampilannya.
  const HariSekolah(this.label);
}

// Data satu jadwal pelajaran, termasuk periode, waktu, dan pengajar.
class JadwalPelajaran {
  // ID unik jadwal.
  final int id;
  // Tahun ajaran tempat jadwal berlaku.
  final String tahunAjaran;
  // Semester tempat jadwal berlaku.
  final Semester semester;
  // Kelas terkait; null untuk jadwal yang tidak terikat pada kelas.
  final String? kelas;
  // Hari pelaksanaan jadwal.
  final HariSekolah hari;
  // Waktu mulai sebagai jumlah menit sejak tengah malam.
  final int? mulaiMenit;
  // Waktu selesai sebagai jumlah menit sejak tengah malam.
  final int? selesaiMenit;
  // Nomor jam pelajaran jika waktu spesifik tidak tersedia.
  final String? jamKe;
  // Nama mata pelajaran.
  final String mataPelajaran;
  // Kode mata pelajaran jika tersedia.
  final String? kodeMapel;
  // Nama guru pengajar.
  final String guru;
  // Kode guru jika tersedia.
  final String? kodeGuru;
  // Nama ruang pelaksanaan jika tersedia.
  final String? ruang;

  // Membuat jadwal dengan nilai wajib dan rincian opsional.
  const JadwalPelajaran({
    required this.id,
    required this.tahunAjaran,
    required this.semester,
    this.kelas,
    required this.hari,
    required this.mulaiMenit,
    required this.selesaiMenit,
    this.jamKe,
    required this.mataPelajaran,
    this.kodeMapel,
    required this.guru,
    this.kodeGuru,
    this.ruang,
  });

  // Format waktu mulai-selesai, atau tampilkan nomor jam sebagai alternatif.
  String get tampilanWaktu {
    // Gunakan rentang jam jika kedua batas waktu tersedia.
    if (mulaiMenit != null && selesaiMenit != null) {
      return '${formatMenit(mulaiMenit!)}–${formatMenit(selesaiMenit!)}';
    }
    // Gunakan nomor jam jika informasi waktu tidak tersedia.
    if (jamKe != null && jamKe!.isNotEmpty) return 'Jam $jamKe';
    // Beri keterangan jika waktu sama sekali belum diatur.
    return 'Waktu belum diatur';
  }

  // Gabungkan kelas dan ruang yang tersedia menjadi keterangan lokasi.
  String get tampilanLokasi => [
    if (kelas != null && kelas!.isNotEmpty) 'Kelas $kelas',
    if (ruang != null && ruang!.isNotEmpty) ruang!,
  ].join(' · ');

  /// Membuat salinan jadwal dan mempertahankan nilai yang tidak diganti.
  JadwalPelajaran copyWith({
    int? id,
    String? tahunAjaran,
    Semester? semester,
    String? kelas,
    HariSekolah? hari,
    int? mulaiMenit,
    int? selesaiMenit,
    String? jamKe,
    String? mataPelajaran,
    String? kodeMapel,
    String? guru,
    String? kodeGuru,
    String? ruang,
  }) => JadwalPelajaran(
    // Gunakan nilai baru jika diberikan, selain itu pakai nilai saat ini.
    id: id ?? this.id,
    tahunAjaran: tahunAjaran ?? this.tahunAjaran,
    semester: semester ?? this.semester,
    kelas: kelas ?? this.kelas,
    hari: hari ?? this.hari,
    mulaiMenit: mulaiMenit ?? this.mulaiMenit,
    selesaiMenit: selesaiMenit ?? this.selesaiMenit,
    jamKe: jamKe ?? this.jamKe,
    mataPelajaran: mataPelajaran ?? this.mataPelajaran,
    kodeMapel: kodeMapel ?? this.kodeMapel,
    guru: guru ?? this.guru,
    kodeGuru: kodeGuru ?? this.kodeGuru,
    ruang: ruang ?? this.ruang,
  );

  /// Mengubah jadwal menjadi JSON untuk penyimpanan lokal.
  Map<String, Object?> toJson() => {
    // Simpan enum sebagai nama agar dapat dipulihkan kembali.
    'id': id,
    'tahunAjaran': tahunAjaran,
    'semester': semester.name,
    'kelas': kelas,
    'hari': hari.name,
    'mulaiMenit': mulaiMenit,
    'selesaiMenit': selesaiMenit,
    'jamKe': jamKe,
    'mataPelajaran': mataPelajaran,
    'kodeMapel': kodeMapel,
    'guru': guru,
    'kodeGuru': kodeGuru,
    'ruang': ruang,
  };

  /// Membuat model jadwal dari JSON penyimpanan lokal.
  factory JadwalPelajaran.fromJson(Map<String, dynamic> json) =>
      JadwalPelajaran(
        // Pulihkan field wajib dan opsional dari data tersimpan.
        id: json['id'] as int,
        tahunAjaran: json['tahunAjaran'] as String,
        semester: Semester.values.byName(json['semester'] as String),
        kelas: json['kelas'] as String?,
        hari: HariSekolah.values.byName(json['hari'] as String),
        mulaiMenit: json['mulaiMenit'] as int?,
        selesaiMenit: json['selesaiMenit'] as int?,
        jamKe: json['jamKe'] as String?,
        mataPelajaran: json['mataPelajaran'] as String,
        kodeMapel: json['kodeMapel'] as String?,
        guru: json['guru'] as String,
        kodeGuru: json['kodeGuru'] as String?,
        ruang: json['ruang'] as String?,
      );
}

/// Mengubah jumlah menit sejak tengah malam menjadi format jam.menit.
String formatMenit(int menit) {
  // Hitung jam dan isi dengan nol agar selalu dua digit.
  final jam = (menit ~/ 60).toString().padLeft(2, '0');
  // Hitung sisa menit dan isi dengan nol agar selalu dua digit.
  final sisaMenit = (menit % 60).toString().padLeft(2, '0');
  // Gabungkan bagian jam dan menit.
  return '$jam.$sisaMenit';
}
