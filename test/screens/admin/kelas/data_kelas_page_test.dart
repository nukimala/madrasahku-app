import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aplikasimadrasahku/models/kelas_model.dart';
import 'package:aplikasimadrasahku/screens/admin/kelas/data_kelas_page.dart';
import 'package:aplikasimadrasahku/screens/admin/kelas/tambah_kelas_page.dart';

void main() {
  testWidgets('filters the real class list by grade level', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DataKelasPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('filter-tingkat')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter-tingkat-8')));
    await tester.pumpAndSettle();

    expect(find.text('8A'), findsOneWidget);
    expect(find.text('8B'), findsOneWidget);
    expect(find.text('8C'), findsOneWidget);
    expect(find.text('9A'), findsNothing);
    expect(find.text('Nonaktif'), findsNothing);
  });

  testWidgets('wali kelas defaults to Belum ditentukan without dummy list', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TambahKelasPage()));
    await tester.pumpAndSettle();

    expect(find.text('Belum ditentukan'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.byType(TambahKelasPage), findsOneWidget);
  });

  testWidgets('editing kelas with non-matching waliKelas casing does not crash', (
    tester,
  ) async {
    const kelas = KelasItem(
      id: 1,
      nama: '7',
      tingkat: '7',
      waliKelas: 'Drs. SAID',
      tahunAjaran: '2026/2027',
    );

    await tester.pumpWidget(const MaterialApp(home: TambahKelasPage(kelas: kelas)));
    await tester.pumpAndSettle();

    expect(find.text('Ubah Data Kelas'), findsOneWidget);
    expect(find.text('Drs. SAID'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing kelas with empty waliKelas and custom tingkat does not crash', (
    tester,
  ) async {
    const kelas = KelasItem(
      id: 2,
      nama: '7A',
      tingkat: 'VII',
      waliKelas: '',
      tahunAjaran: '2026/2027',
    );

    await tester.pumpWidget(const MaterialApp(home: TambahKelasPage(kelas: kelas)));
    await tester.pumpAndSettle();

    expect(find.text('Ubah Data Kelas'), findsOneWidget);
    expect(find.text('Belum ditentukan'), findsOneWidget);
    expect(find.text('VII'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
