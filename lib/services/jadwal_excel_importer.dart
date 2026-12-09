import 'dart:typed_data'; // Menyediakan tipe byte untuk isi file yang dipilih.
import 'dart:convert'; // Mendekode teks dari bagian-bagian workbook.

import 'package:archive/archive.dart'; // Membaca berkas ZIP di dalam file .xlsx.
import 'package:xml/xml.dart'; // Membaca struktur XML workbook Excel.

import '../models/jadwal_model.dart'; // Model jadwal serta enum hari dan semester.

// Hasil pembacaan Excel yang siap ditinjau sebelum disimpan.
class JadwalImportHasil {
  // Jadwal yang berhasil dibaca dari lembar kerja.
  final List<JadwalPelajaran> jadwal;
  // Tahun ajaran yang ditemukan pada file.
  final String tahunAjaran;
  // Semester yang ditemukan pada file.
  final Semester semester;
  // Nama lembar kerja tempat jadwal dibaca.
  final String namaSheet;
  // Catatan tentang data yang perlu diperiksa pengguna.
  final List<String> catatan;

  // Membuat hasil impor dengan seluruh informasi wajib.
  const JadwalImportHasil({
    required this.jadwal,
    required this.tahunAjaran,
    required this.semester,
    required this.namaSheet,
    required this.catatan,
  });
}

// Membaca berbagai format workbook Excel dan mengubahnya menjadi jadwal.
class JadwalExcelImporter {
  // Pemetaan kode mapel pada format tabel matriks ke nama mapel.
  static const _mapelByCode = {
    'A': 'Qur’an Hadits',
    'B': 'Akidah Akhlaq',
    'C': 'Fikih',
    'D': 'SKI',
    'E': 'Bahasa Arab',
    'F': 'PPKn',
    'G': 'Bahasa Indonesia',
    'H': 'IPS Terpadu',
    'I': 'IPA Terpadu',
    'J': 'Matematika',
    'K': 'Bahasa Inggris',
    'L': 'Penjaskes',
    'M': 'SBK/Prakarya',
    'N': 'Bahasa Jawa',
    'O': 'Tahfidzul Qur’an/QH-B',
    'P': 'TIK',
    'R': 'BTA',
    'S': 'Ta’lim Muta’alim',
    'T': 'Aswaja',
    'U': 'Mabadiul Fiqiyah',
    'W': 'Nariyahan',
    'X': 'Upacara',
    'Y': 'Tahlilan',
  };

  /// Membaca workbook lalu memilih format jadwal yang dikenali.
  static JadwalImportHasil parse(Uint8List bytes) {
    // Buka file Excel menjadi kumpulan lembar dan baris teks.
    final sheets = _decodeWorkbook(bytes);
    for (final entry in sheets.entries) {
      final rows = entry.value;
      // Coba kenali format matriks, dengan kelas tersusun pada kolom.
      final matrixHeader = _findMatrixHeader(rows);
      if (matrixHeader != null) {
        return _parseMatrix(entry.key, rows, matrixHeader);
      }

      // Jika bukan matriks, coba kenali format tabel dengan satu jadwal per baris.
      final flatHeader = _findFlatHeader(rows);
      if (flatHeader != null) {
        return _parseFlat(entry.key, rows, flatHeader);
      }
    }

    // Berhenti dengan petunjuk jika tidak ada pola header yang cocok.
    throw const FormatException(
      'Format jadwal tidak dikenali. Pastikan file memiliki kolom HARI dan JAM.',
    );
  }

  /// Mencari header format matriks yang mengelompokkan jadwal per kelas.
  static _MatrixHeader? _findMatrixHeader(List<List<String>> rows) {
    // Header matriks memakai satu baris label dan satu baris nama kelas.
    for (var rowIndex = 0; rowIndex + 1 < rows.length; rowIndex++) {
      // Normalisasi teks header agar pemeriksaan konsisten.
      final headers = rows[rowIndex].map(_normalizeHeader).toList();
      if (headers.contains('hari') &&
          headers.contains('jam') &&
          headers.contains('kelas')) {
        // Catat posisi kolom hari dan jam pelajaran.
        final dayColumn = headers.indexOf('hari');
        final periodColumn = headers.indexOf('jam');
        final classColumns = <_ClassColumn>[];
        // Baca nama kelas dari baris tepat di bawah header.
        for (var column = 2; column < rows[rowIndex + 1].length; column++) {
          final label = _normalizeCode(rows[rowIndex + 1][column]);
          if (label.isEmpty) continue;
          if (headers.length > column &&
              _normalizeHeader(headers[column]) == 'keterangan') {
            break;
          }
          // Hentikan pembacaan setelah rentang kolom kelas yang didukung.
          if (column > 16) break;
          // Kolom genap berisi kode kelas; kolom berikutnya dipakai untuk kode guru.
          if (column.isEven) {
            classColumns.add(_ClassColumn(column, label));
          }
        }
        if (classColumns.isNotEmpty) {
          // Kembalikan posisi header dan kolom kelas yang berhasil ditemukan.
          return _MatrixHeader(
            headerRow: rowIndex,
            dayColumn: dayColumn,
            periodColumn: periodColumn,
            classColumns: classColumns,
          );
        }
      }
    }
    // Null berarti tidak ditemukan header matriks yang cocok.
    return null;
  }

  /// Mencari header format tabel yang menyimpan satu jadwal per baris.
  static _FlatHeader? _findFlatHeader(List<List<String>> rows) {
    for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      // Buat pemetaan nama kolom yang dinormalisasi ke indeks kolom.
      final headers = <String, int>{};
      for (var column = 0; column < rows[rowIndex].length; column++) {
        final label = _normalizeHeader(rows[rowIndex][column]);
        if (label.isNotEmpty) headers[label] = column;
      }
      // Header wajib digunakan untuk mengenali format tabel datar.
      if (headers.containsKey('hari') &&
          headers.containsKey('jam ke') &&
          headers.containsKey('nama mata pelajaran')) {
        return _FlatHeader(rowIndex, headers);
      }
    }
    return null;
  }

  /// Membaca jadwal dari tabel dengan satu baris untuk setiap jadwal.
  static JadwalImportHasil _parseFlat(
    String sheetName,
    List<List<String>> rows,
    _FlatHeader header,
  ) {
    // Kumpulkan catatan validasi dan jadwal yang berhasil dibaca.
    final catatan = <String>[];
    final schedules = <JadwalPelajaran>[];
    String? schoolYear;
    Semester? semester;
    final column = header.columns;

    // Mulai membaca setelah baris header.
    for (var rowIndex = header.row + 1; rowIndex < rows.length; rowIndex++) {
      final row = rows[rowIndex];
      // Ambil informasi dasar untuk menentukan apakah baris berisi jadwal.
      final dayText = _valueAt(row, column['hari']);
      final lesson = _valueAt(row, column['jam ke']);
      final subject = _valueAt(row, column['nama mata pelajaran']);
      if (dayText.isEmpty && lesson.isEmpty && subject.isEmpty) continue;

      // Lewati baris jika nama harinya tidak dikenali.
      final day = _parseDay(dayText);
      if (day == null) {
        catatan.add('Baris ${rowIndex + 1}: hari tidak dikenali ($dayText).');
        continue;
      }

      // Baca dan validasi rentang waktu jika waktu dicantumkan.
      final rawStart = _valueAt(row, column['jam mulai']);
      final rawEnd = _valueAt(row, column['jam selesai']);
      final start = rawStart.isEmpty ? null : _parseTime(rawStart);
      final end = rawEnd.isEmpty ? null : _parseTime(rawEnd);
      if ((rawStart.isEmpty != rawEnd.isEmpty) ||
          (rawStart.isNotEmpty &&
              (start == null || end == null || end <= start))) {
        catatan.add('Baris ${rowIndex + 1}: waktu pelajaran tidak valid.');
        continue;
      }

      // Ambil periode dan gunakan nilai pertama yang tersedia sebagai acuan.
      final rowYear = _valueAt(row, column['tahun ajaran']);
      final rowSemester = _parseSemester(
        _valueAt(row, column['semester ganjil/genap']),
      );
      schoolYear ??= rowYear.isEmpty ? null : rowYear;
      semester ??= rowSemester;
      // Catat dan lewati baris yang memakai tahun ajaran berbeda.
      if (rowYear.isNotEmpty && schoolYear != rowYear) {
        catatan.add(
          'Baris ${rowIndex + 1}: tahun ajaran berbeda dari baris sebelumnya.',
        );
        continue;
      }
      // Catat dan lewati baris yang memakai semester berbeda.
      if (rowSemester != null && semester != rowSemester) {
        catatan.add(
          'Baris ${rowIndex + 1}: semester berbeda dari baris sebelumnya.',
        );
        continue;
      }

      // Ambil informasi guru dan susun model dari nilai-nilai pada baris.
      final teacher = _valueAt(row, column['nama guru']);
      final teacherCode = _valueAt(row, column['kode guru']);
      schedules.add(
        JadwalPelajaran(
          id: 0,
          tahunAjaran: rowYear.isEmpty ? (schoolYear ?? '') : rowYear,
          semester: rowSemester ?? semester ?? Semester.ganjil,
          kelas: _nullableValue(_valueAt(row, column['kelas'])),
          hari: day,
          mulaiMenit: start,
          selesaiMenit: end,
          jamKe: lesson,
          mataPelajaran: subject,
          kodeMapel: _nullableValue(
            _valueAt(row, column['kode mata pelajaran']),
          ),
          guru: teacher.isEmpty ? 'Guru belum ditentukan' : teacher,
          kodeGuru: _nullableValue(teacherCode),
          ruang: null,
        ),
      );
      // Beri catatan jika informasi guru atau kelas tidak dicantumkan.
      if (teacher.isEmpty) {
        catatan.add('Baris ${rowIndex + 1}: nama guru belum dicantumkan.');
      }
      if (_valueAt(row, column['kelas']).isEmpty) {
        catatan.add('Baris ${rowIndex + 1}: kelas tidak dicantumkan.');
      }
    }

    // Tolak file yang tidak menghasilkan jadwal valid.
    if (schedules.isEmpty) {
      throw const FormatException('Tidak ada baris jadwal valid di file.');
    }
    // Periode harus tersedia agar jadwal dapat disimpan ke konteks yang benar.
    if (schoolYear == null || semester == null) {
      throw const FormatException(
        'Tahun ajaran dan semester harus tersedia di file.',
      );
    }
    // Kembalikan jadwal, periode, lembar kerja, dan catatan pemeriksaan.
    return JadwalImportHasil(
      jadwal: schedules,
      tahunAjaran: schoolYear,
      semester: semester,
      namaSheet: sheetName,
      catatan: catatan,
    );
  }

  /// Membaca jadwal dari tabel matriks dengan kelas sebagai kolom.
  static JadwalImportHasil _parseMatrix(
    String sheetName,
    List<List<String>> rows,
    _MatrixHeader header,
  ) {
    // Siapkan hasil, catatan, dan pemetaan kode guru ke nama guru.
    final catatan = <String>[];
    final schedules = <JadwalPelajaran>[];
    final teacherNames = <String, String>{};
    var schoolYear = '';
    var semester = Semester.ganjil;

    // Cari tahun ajaran, semester, dan daftar kode guru pada seluruh lembar.
    for (final row in rows) {
      final joined = row.join(' ');
      final yearMatch = RegExp(r'20\d{2}\s*[/\-]\s*20\d{2}').firstMatch(joined);
      if (schoolYear.isEmpty && yearMatch != null) {
        // Samakan pemisah tahun ajaran menjadi garis miring.
        schoolYear = yearMatch
            .group(0)!
            .replaceAll(' ', '')
            .replaceAll('-', '/');
      }
      // Kenali semester dari teks yang terdapat di baris.
      if (joined.toLowerCase().contains('semester genap')) {
        semester = Semester.genap;
      } else if (joined.toLowerCase().contains('semester ganjil')) {
        semester = Semester.ganjil;
      }

      // Kolom yang ditentukan berisi kode dan nama guru.
      final code = _normalizeCode(_valueAt(row, 17));
      final name = _valueAt(row, 18);
      if (code.isNotEmpty && name.isNotEmpty) {
        teacherNames[code] = name;
      }
    }
    // Format matriks tidak dapat digunakan tanpa tahun ajaran.
    if (schoolYear.isEmpty) {
      throw const FormatException(
        'Tahun ajaran tidak ditemukan pada file jadwal.',
      );
    }

    // Simpan hari terakhir karena nama hari pada matriks dapat berupa sel gabungan.
    HariSekolah? currentDay;
    for (
      var rowIndex = header.headerRow + 2;
      rowIndex < rows.length;
      rowIndex++
    ) {
      final row = rows[rowIndex];
      // Perbarui hari aktif saat baris memuat nama hari baru.
      final dayText = _valueAt(row, header.dayColumn);
      if (dayText.isNotEmpty) {
        final parsedDay = _parseDay(dayText);
        if (parsedDay == null) {
          // Hentikan setelah blok Sabtu jika baris berikutnya bukan hari sekolah.
          if (currentDay == HariSekolah.sabtu && schedules.isNotEmpty) break;
          catatan.add('Baris ${rowIndex + 1}: hari tidak dikenali ($dayText).');
          currentDay = null;
          continue;
        }
        currentDay = parsedDay;
      }
      // Lewati baris sebelum hari dikenali.
      if (currentDay == null) continue;

      // Ambil nomor jam pelajaran dan lewati baris kosong.
      final lesson = _normalizeCode(_valueAt(row, header.periodColumn));
      if (lesson.isEmpty) continue;
      // Setiap kolom kelas dapat berisi satu jadwal pada jam ini.
      for (final classColumn in header.classColumns) {
        final subjectCode = _normalizeCode(_valueAt(row, classColumn.column));
        if (subjectCode.isEmpty) continue;
        // Baca kode guru di kolom sesudah kode mapel.
        final rawTeacherCode = _valueAt(row, classColumn.column + 1);
        // Uraikan kode guru dan cari nama yang dikenal.
        final teacherCodes = _teacherCodes(rawTeacherCode, teacherNames);
        final teachers = teacherCodes
            .map((teacherCode) => teacherNames[teacherCode])
            .whereType<String>()
            .toList();
        final unknownCodes = teacherCodes
            .where((teacherCode) => !teacherNames.containsKey(teacherCode))
            .toList();
        // Catat kode guru yang tidak memiliki nama pada daftar guru.
        if (unknownCodes.isNotEmpty) {
          catatan.add(
            'Baris ${rowIndex + 1}, kelas ${classColumn.name}: '
            'kode guru ${unknownCodes.join(', ')} tidak ditemukan.',
          );
        }
        // Catat jika sel kode guru kosong.
        if (rawTeacherCode.isEmpty) {
          catatan.add(
            'Baris ${rowIndex + 1}, kelas ${classColumn.name}: '
            'kode guru tidak dicantumkan.',
          );
        }

        // Bentuk model jadwal dari hari, jam, kelas, mapel, dan guru.
        schedules.add(
          JadwalPelajaran(
            id: 0,
            tahunAjaran: schoolYear,
            semester: semester,
            kelas: classColumn.name,
            hari: currentDay,
            mulaiMenit: null,
            selesaiMenit: null,
            jamKe: lesson,
            mataPelajaran:
                // Gunakan nama hasil pemetaan atau tampilkan kode yang tidak dikenal.
                _mapelByCode[subjectCode] ?? 'Kode mapel $subjectCode',
            kodeMapel: subjectCode,
            guru: teachers.isEmpty
                ? (rawTeacherCode.isEmpty
                      ? 'Guru belum ditentukan'
                      : 'Kode guru ${rawTeacherCode.trim()}')
                : teachers.join(' / '),
            kodeGuru: _nullableValue(rawTeacherCode),
            ruang: null,
          ),
        );
      }
    }

    // Pastikan lembar menghasilkan setidaknya satu jadwal.
    if (schedules.isEmpty) {
      throw const FormatException('Tidak ada jadwal valid di lembar ini.');
    }
    // Kembalikan hasil parsing matriks dan catatan yang terkumpul.
    return JadwalImportHasil(
      jadwal: schedules,
      tahunAjaran: schoolYear,
      semester: semester,
      namaSheet: sheetName,
      catatan: catatan,
    );
  }

  /// Memecah kode guru gabungan menjadi kode-kode terpisah jika dikenali.
  static List<String> _teacherCodes(
    String rawCode,
    Map<String, String> teacherNames,
  ) {
    // Normalisasi kode agar spasi dan variasi huruf tidak mengganggu pencocokan.
    final normalized = _normalizeCode(rawCode);
    if (normalized.isEmpty) return [];
    final combined = RegExp(r'^(\d+)\.(\d+)$').firstMatch(normalized);
    if (combined != null) {
      // Ambil dua bagian kode guru yang dipisahkan titik.
      final first = combined.group(1)!;
      final second = combined.group(2)!;
      if (teacherNames.containsKey(first) && teacherNames.containsKey(second)) {
        // Pisahkan kode gabungan hanya jika kedua guru memang terdaftar.
        return [first, second];
      }
    }
    // Perlakukan nilai lainnya sebagai satu kode guru.
    return [normalized];
  }

  /// Mengubah teks hari menjadi enum hari sekolah yang didukung.
  static HariSekolah? _parseDay(String value) {
    // Samakan kapitalisasi dan tanda baca sebelum pencocokan.
    final day = value
        .trim()
        .toUpperCase()
        .replaceAll('’', "'")
        .replaceAll('.', '');
    return switch (day) {
      'SENIN' => HariSekolah.senin,
      'SELASA' => HariSekolah.selasa,
      'RABU' => HariSekolah.rabu,
      'KAMIS' => HariSekolah.kamis,
      "JUM'AT" || 'JUMAT' || 'JUM’AT' => HariSekolah.jumat,
      'SABTU' => HariSekolah.sabtu,
      _ => null,
    };
  }

  /// Mengenali semester ganjil atau genap dari teks sel.
  static Semester? _parseSemester(String value) {
    // Gunakan huruf kecil agar pencocokan tidak peka kapitalisasi.
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('ganjil')) return Semester.ganjil;
    if (normalized.contains('genap')) return Semester.genap;
    return null;
  }

  /// Mengubah teks jam menjadi jumlah menit sejak tengah malam.
  static int? _parseTime(String value) {
    // Cari jam dan menit dengan pemisah titik atau titik dua.
    final match = RegExp(r'(\d{1,2})[.:](\d{2})').firstMatch(value);
    if (match == null) return null;
    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    // Tolak nilai di luar rentang jam dan menit yang valid.
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }

  /// Menyamakan format kode teks atau angka dari Excel.
  static String _normalizeCode(String value) {
    final trimmed = value.trim();
    final numeric = double.tryParse(trimmed);
    // Hilangkan akhiran desimal pada kode angka yang sebenarnya bulat.
    if (numeric != null && numeric == numeric.truncateToDouble()) {
      return numeric.toInt().toString();
    }
    // Gunakan huruf kapital untuk kode nonangka.
    return trimmed.toUpperCase();
  }

  // Rapikan header dengan menghapus spasi tepi dan merapatkan spasi berulang.
  static String _normalizeHeader(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  // Ambil nilai kolom jika indeksnya tersedia, lalu hilangkan spasi tepi.
  static String _valueAt(List<String> row, int? column) {
    if (column == null || column < 0 || column >= row.length) return '';
    return row[column].trim();
  }

  // Ubah teks kosong menjadi null untuk field opsional.
  static String? _nullableValue(String value) =>
      value.trim().isEmpty ? null : value.trim();

  /// Membaca struktur ZIP dan XML untuk menghasilkan baris dari setiap lembar.
  static Map<String, List<List<String>>> _decodeWorkbook(Uint8List bytes) {
    // File .xlsx adalah arsip ZIP yang berisi XML workbook dan lembar.
    final archive = ZipDecoder().decodeBytes(bytes);
    // Baca daftar lembar dan relasi lokasi file XML-nya.
    final workbookDocument = _readXml(archive, 'xl/workbook.xml');
    final relationshipsDocument = _readXml(
      archive,
      'xl/_rels/workbook.xml.rels',
    );
    // Petakan ID relasi workbook ke path berkas lembar kerja.
    final relationships = <String, String>{};
    for (final relationship in relationshipsDocument.findAllElements(
      'Relationship',
      namespace: '*',
    )) {
      final id = _attribute(relationship, 'Id');
      final target = _attribute(relationship, 'Target');
      if (id.isNotEmpty && target.isNotEmpty) {
        // Normalisasi path agar dapat dicari di dalam arsip.
        relationships[id] = _resolveWorkbookPath(target);
      }
    }

    // Muat kamus shared strings, yang dipakai banyak sel Excel.
    final sharedStrings = <String>[];
    final sharedStringsFile = archive.findFile('xl/sharedStrings.xml');
    if (sharedStringsFile != null) {
      final document = XmlDocument.parse(
        utf8.decode(sharedStringsFile.content as List<int>),
      );
      // Gabungkan teks dari setiap entri string bersama.
      for (final item in document.findAllElements('si', namespace: '*')) {
        sharedStrings.add(
          item
              .findAllElements('t', namespace: '*')
              .map((text) => text.innerText)
              .join(),
        );
      }
    }

    // Baca isi setiap lembar menggunakan relasi workbook.
    final sheets = <String, List<List<String>>>{};
    for (final sheet in workbookDocument.findAllElements(
      'sheet',
      namespace: '*',
    )) {
      final name = _attribute(sheet, 'name');
      final relationshipId = _attribute(sheet, 'id');
      final path = relationships[relationshipId];
      // Lewati lembar yang tidak memiliki nama atau relasi file.
      if (name.isEmpty || path == null) continue;
      final document = _readXml(archive, path);
      sheets[name] = _readRows(document, sharedStrings);
    }
    // Tolak workbook jika tidak memiliki lembar yang dapat dibaca.
    if (sheets.isEmpty) {
      throw const FormatException('File tidak memiliki lembar jadwal.');
    }
    return sheets;
  }

  /// Membaca satu bagian XML dari arsip dan melaporkan jika file tidak ada.
  static XmlDocument _readXml(Archive archive, String path) {
    final file = archive.findFile(path);
    if (file == null) {
      throw FormatException('Bagian file Excel tidak ditemukan: $path');
    }
    // Dekode isi file sebagai UTF-8 dan uraikan dokumen XML.
    return XmlDocument.parse(utf8.decode(file.content as List<int>));
  }

  /// Mengubah XML lembar kerja menjadi matriks nilai sel.
  static List<List<String>> _readRows(
    XmlDocument document,
    List<String> sharedStrings,
  ) {
    // Baris akan diisi dengan daftar nilai sesuai indeks kolom.
    final rows = <List<String>>[];
    // Temukan bagian yang berisi baris-baris lembar.
    final sheetData = document.findAllElements('sheetData', namespace: '*');
    // Kembalikan daftar kosong jika lembar tidak memiliki data.
    if (sheetData.isEmpty) return rows;
    for (final xmlRow in sheetData.first.findElements('row', namespace: '*')) {
      // Gunakan nomor baris Excel agar sel kosong di tengah tetap terwakili.
      final rowNumber =
          int.tryParse(_attribute(xmlRow, 'r')) ?? rows.length + 1;
      while (rows.length < rowNumber) {
        rows.add([]);
      }

      // Simpan nilai berdasarkan indeks kolom dan catat kolom paling kanan.
      final values = <int, String>{};
      var maxColumn = -1;
      for (final cell in xmlRow.findElements('c', namespace: '*')) {
        // Tentukan indeks kolom dari referensi sel, misalnya A1 atau AB4.
        final reference = _attribute(cell, 'r');
        final column = _columnIndex(reference);
        if (column == null) continue;
        maxColumn = column > maxColumn ? column : maxColumn;
        final type = _attribute(cell, 't');
        // Ambil nilai dasar sel jika tersedia.
        final valueNodes = cell.findElements('v', namespace: '*');
        final valueNode = valueNodes.isEmpty ? null : valueNodes.first;
        var value = valueNode?.innerText ?? '';
        if (type == 's' && value.isNotEmpty) {
          // Sel bertipe shared string menyimpan indeks ke kamus bersama.
          final index = int.tryParse(value);
          if (index == null || index < 0 || index >= sharedStrings.length) {
            throw FormatException(
              'Referensi teks Excel tidak valid pada sel $reference.',
            );
          }
          value = sharedStrings[index];
        } else if (type == 'inlineStr') {
          // Gabungkan teks jika sel menyimpan string langsung di dalam XML.
          value = cell
              .findAllElements('t', namespace: '*')
              .map((text) => text.innerText)
              .join();
        }
        // Simpan nilai teks yang sudah dibersihkan pada kolomnya.
        values[column] = value.trim();
      }

      // Buat baris lengkap hingga kolom terjauh, termasuk sel kosong.
      rows[rowNumber - 1] = maxColumn < 0
          ? []
          : List.generate(maxColumn + 1, (column) => values[column] ?? '');
    }
    return rows;
  }

  // Ambil atribut XML berdasarkan nama lokalnya.
  static String _attribute(XmlElement element, String name) =>
      _findAttribute(element, name);

  // Cari nilai atribut tanpa bergantung pada namespace XML.
  static String _findAttribute(XmlElement element, String name) {
    for (final attribute in element.attributes) {
      if (attribute.name.local == name) return attribute.value;
    }
    return '';
  }

  /// Mengubah referensi kolom Excel seperti A atau AB menjadi indeks mulai nol.
  static int? _columnIndex(String reference) {
    // Ambil huruf kolom di awal referensi sel.
    final letters = RegExp(r'^[A-Z]+').firstMatch(reference)?.group(0);
    if (letters == null) return null;
    var column = 0;
    // Hitung nomor kolom dengan sistem huruf basis 26 Excel.
    for (final letter in letters.codeUnits) {
      column = column * 26 + letter - 64;
    }
    // Ubah nomor kolom Excel yang mulai dari satu menjadi indeks mulai nol.
    return column - 1;
  }

  /// Menormalkan path tujuan relasi lembar kerja di dalam workbook.
  static String _resolveWorkbookPath(String target) {
    // Path absolut relatif arsip dimulai dari akar; lainnya berada di folder xl.
    final path = target.startsWith('/') ? target.substring(1) : 'xl/$target';
    final segments = <String>[];
    // Selesaikan segmen relatif agar path dapat dicari di dalam arsip.
    for (final segment in path.replaceAll('\\', '/').split('/')) {
      if (segment.isEmpty || segment == '.') continue;
      if (segment == '..') {
        if (segments.isNotEmpty) segments.removeLast();
      } else {
        segments.add(segment);
      }
    }
    return segments.join('/');
  }
}

class _FlatHeader {
  final int row;
  final Map<String, int> columns;

  const _FlatHeader(this.row, this.columns);
}

class _MatrixHeader {
  final int headerRow;
  final int dayColumn;
  final int periodColumn;
  final List<_ClassColumn> classColumns;

  const _MatrixHeader({
    required this.headerRow,
    required this.dayColumn,
    required this.periodColumn,
    required this.classColumns,
  });
}

class _ClassColumn {
  final int column;
  final String name;

  const _ClassColumn(this.column, this.name);
}
