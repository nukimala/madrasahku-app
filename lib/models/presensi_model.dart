/// Daftar status presensi yang didukung aplikasi.
/// Dipakai untuk menentukan label badge, warna, dan aturan scan.
enum StatusPresensi {
  belumPresensi,
  tepatWaktu,
  terlambat,
  izin,
  sakit,
  dinasLuar,
  alpa,
}

/// Label/kategori status untuk kebutuhan tampilan dan validasi.
extension StatusPresensiInfo on StatusPresensi {
  String get label => switch (this) {
    StatusPresensi.belumPresensi => 'Belum Presensi',
    StatusPresensi.tepatWaktu => 'Hadir Tepat Waktu',
    StatusPresensi.terlambat => 'Hadir Terlambat',
    StatusPresensi.izin => 'Izin',
    StatusPresensi.sakit => 'Sakit',
    StatusPresensi.dinasLuar => 'Dinas Luar/Pelatihan',
    StatusPresensi.alpa => 'Alpa/Tanpa Keterangan',
  };

  /// Status yang menggantikan kehadiran fisik, sehingga tidak perlu scan.
  bool get nonHadir =>
      this == StatusPresensi.izin ||
      this == StatusPresensi.sakit ||
      this == StatusPresensi.dinasLuar ||
      this == StatusPresensi.alpa;

  bool get hadir =>
      this == StatusPresensi.tepatWaktu || this == StatusPresensi.terlambat;
}

/// Jenis scan presensi: scan pertama = datang, scan berikutnya = pulang.
enum JenisScan { datang, pulang }

/// Log satu kali scan (disimpan sebagai jejak/bukti scan).
/// Berisi waktu dan koordinat saat scan.
class ScanLog {
  final DateTime waktu;
  final double latitude;
  final double longitude;
  final double jarakMeter;

  const ScanLog({
    required this.waktu,
    required this.latitude,
    required this.longitude,
    required this.jarakMeter,
  });
}

/// Data presensi harian satu guru.
/// `logs` menyimpan riwayat scan hari itu; `status` menyimpan status kehadiran.
class PresensiHarian {
  final String guru;
  final DateTime tanggal;
  final List<ScanLog> logs;
  StatusPresensi status;

  PresensiHarian({
    required this.guru,
    required this.tanggal,
    List<ScanLog>? logs,
    this.status = StatusPresensi.belumPresensi,
  }) : logs = logs ?? [];

  DateTime? get jamDatang => logs.isEmpty ? null : logs.first.waktu;
  DateTime? get jamPulang => logs.length > 1 ? logs.last.waktu : null;
}

/// Hasil validasi lokasi GPS/geofence.
/// Dipakai oleh halaman konfirmasi untuk menampilkan jarak & alasan gagal/valid.
class HasilLokasi {
  final bool valid;
  final String pesan;
  final double? jarakMeter;
  final double? latitude;
  final double? longitude;

  const HasilLokasi({
    required this.valid,
    required this.pesan,
    this.jarakMeter,
    this.latitude,
    this.longitude,
  });

  factory HasilLokasi.gagal(String pesan, {double? jarakMeter}) =>
      HasilLokasi(valid: false, pesan: pesan, jarakMeter: jarakMeter);
}

/// Hasil proses simpan presensi ke server (sukses/gagal + pesan + jenis scan).
class HasilSimpan {
  final bool berhasil;
  final String pesan;
  final JenisScan? jenis;

  const HasilSimpan({required this.berhasil, required this.pesan, this.jenis});
}