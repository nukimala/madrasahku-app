import 'package:flutter_test/flutter_test.dart';

import 'package:aplikasimadrasahku/models/presensi_model.dart';
import 'package:aplikasimadrasahku/services/api_client.dart';
import 'package:aplikasimadrasahku/services/presensi_service.dart';

void main() {
  test('hanya menerima token QR resmi sekolah', () {
    final service = PresensiService.instance;

    expect(service.validasiQr(PresensiService.kodeQr), isTrue);
    expect(service.validasiQr('MTS-ALHUDA barcode palsu'), isFalse);
    expect(service.validasiQr(null), isFalse);
  });

  test('batas jam masuk dan deteksi keterlambatan sesuai WIB', () {
    final service = PresensiService.instance;

    expect(service.jamBatasMasuk, '07.00');
    expect(service.terlambatPada(DateTime(2026, 12, 4, 6, 59)), isFalse);
    expect(service.terlambatPada(DateTime(2026, 12, 4, 7, 0)), isFalse);
    expect(service.terlambatPada(DateTime(2026, 12, 4, 7, 1)), isTrue);
  });

  test('status izin, sakit, dinas luar, dan alpa dikenali', () {
    expect(StatusPresensi.izin.label, 'Izin');
    expect(StatusPresensi.sakit.label, 'Sakit');
    expect(StatusPresensi.dinasLuar.label, 'Dinas Luar/Pelatihan');
    expect(StatusPresensi.alpa.label, 'Alpa/Tanpa Keterangan');

    expect(StatusPresensi.izin.nonHadir, isTrue);
    expect(StatusPresensi.sakit.nonHadir, isTrue);
    expect(StatusPresensi.dinasLuar.nonHadir, isTrue);
    expect(StatusPresensi.alpa.nonHadir, isTrue);
    expect(StatusPresensi.tepatWaktu.nonHadir, isFalse);
    expect(StatusPresensi.terlambat.nonHadir, isFalse);
  });

  test('presensi tidak dianggap berhasil tanpa sesi API online', () async {
    ApiClient.instance.clearTokens();
    const guru = 'Guru Tes Rekap Lokal';

    final hasil = await PresensiService.instance.simpan(
      guru,
      const HasilLokasi(
        valid: true,
        pesan: 'Lokasi valid',
        latitude: -7.5,
        longitude: 111.8,
      ),
      qrToken: PresensiService.kodeQr,
    );

    expect(hasil.berhasil, isFalse);
    expect(hasil.pesan, contains('Sesi online'));

    final catatan = PresensiService.instance
        .ambilRekapLokal()
        .where((item) => item['teacher_name'] == guru)
        .toList();
    expect(catatan, isEmpty);
  });
}
