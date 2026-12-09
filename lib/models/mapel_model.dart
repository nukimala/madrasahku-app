// Nama kelompok mapel yang digunakan pada tampilan aplikasi.
const kelompokPai = 'Pendidikan Agama Islam (PAI) & Bahasa Arab';
const kelompokUmum = 'Mata Pelajaran Umum';

// Representasi data satu mata pelajaran.
class MapelItem {
  // ID dari server; null jika belum memiliki ID.
  final int? id;
  // Nama mata pelajaran.
  final String nama;
  // Kode singkat mata pelajaran.
  final String kode;
  // Keterangan tambahan tentang mata pelajaran.
  final String deskripsi;
  // Kelompok mata pelajaran, PAI atau umum.
  final String kelompok;
  // Status aktif menentukan apakah mapel sedang digunakan.
  final bool aktif;

  // Membuat data mapel dengan nilai wajib dan status aktif bawaan.
  const MapelItem({
    this.id,
    required this.nama,
    required this.kode,
    required this.deskripsi,
    required this.kelompok,
    this.aktif = true,
  });

  /// Membuat model mapel dari data JSON API.
  factory MapelItem.fromJson(Map<String, dynamic> json) {
    // Normalisasi kelompok agar pemeriksaan tidak membedakan huruf besar-kecil.
    final rawGroup = (json['kelompok'] ?? json['group'] ?? 'umum').toString().toLowerCase();
    // Tandai kelompok PAI dari kata "agama" atau singkatan "pai".
    final isPai = rawGroup.contains('agama') || rawGroup.contains('pai');
    return MapelItem(
      // Terima ID dalam bentuk angka atau teks.
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? ''),
      // Baca nama dari field API yang didukung.
      nama: (json['nama_mapel'] ?? json['name'] ?? '').toString(),
      // Baca kode dari field API yang didukung.
      kode: (json['kode_mapel'] ?? json['code'] ?? '').toString(),
      // Deskripsi bersifat opsional.
      deskripsi: (json['deskripsi'] ?? '').toString(),
      // Ubah kelompok API menjadi label konsisten yang dipakai aplikasi.
      kelompok: isPai ? kelompokPai : kelompokUmum,
      // Anggap aktif jika field status tidak tersedia, bernilai 1, atau true.
      aktif: json['is_active'] == null || json['is_active'] == 1 || json['is_active'] == true,
    );
  }

  /// Mengubah model menjadi JSON untuk endpoint mata pelajaran.
  Map<String, dynamic> toJson() => {
        // Kirim nama dan kode dengan nama field API.
        'nama_mapel': nama,
        'kode_mapel': kode,
        // Ringkas label kelompok menjadi nilai yang diterima server.
        'kelompok': kelompok == kelompokPai ? 'agama' : 'umum',
      };

  /// Membuat salinan mapel dengan status aktif yang dapat diperbarui.
  MapelItem copyWith({bool? aktif}) => MapelItem(
        // Pertahankan data lain saat mengganti status aktif.
        id: id,
        nama: nama,
        kode: kode,
        deskripsi: deskripsi,
        kelompok: kelompok,
        aktif: aktif ?? this.aktif,
      );
}
