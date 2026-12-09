import '../models/guru_model.dart'; // Model data GuruItem untuk mapping JSON ke objek Dart.
import 'api_client.dart'; // HTTP client terpusat yang sudah menyertakan base URL dan token autentikasi.

/// Layanan CRUD Data Guru dan pengambilan daftar mata pelajaran dari REST API.
class GuruService {
  /// Mengambil seluruh daftar guru dari endpoint GET /guru.
  /// Mendukung parameter opsional [keyword] (pencarian) dan [mapel] (filter bidang studi).
  Future<List<GuruItem>> fetchAll({String? keyword, String? mapel}) async {
    // Susun query parameter hanya jika nilainya terisi.
    final queryParams = <String, String>{};
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['q'] = keyword.trim();
    }
    if (mapel != null && mapel.trim().isNotEmpty) {
      queryParams['bidang_studi'] = mapel.trim();
    }

    // Kirim request GET ke endpoint /guru.
    final res = await ApiClient.instance.get(
      '/guru',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );

    // Lempar Exception jika server mengembalikan error agar bisa ditangkap UI.
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal memuat data guru');
    }

    // Parsing respons baik jika server langsung mengirim List atau membungkusnya di key 'guru'.
    final data = res.data;
    if (data is List) {
      return data
          .map((e) => GuruItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } else if (data is Map && data['guru'] is List) {
      return (data['guru'] as List)
          .map((e) => GuruItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Menambahkan data guru baru ke database melalui endpoint POST /guru.
  Future<GuruItem> create(GuruItem g) async {
    final res = await ApiClient.instance.post('/guru', body: g.toJson());
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal menambahkan data guru');
    }
    // Kembalikan data terbaru dari server (biasanya sudah dilengkapi ID baru).
    if (res.data is Map) {
      return GuruItem.fromJson(Map<String, dynamic>.from(res.data as Map));
    }
    return g;
  }

  /// Memperbarui data guru berdasarkan [id] melalui endpoint PUT /guru/{id}.
  Future<GuruItem> update(int id, GuruItem g) async {
    final res = await ApiClient.instance.put('/guru/$id', body: g.toJson());
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal memperbarui data guru');
    }
    if (res.data is Map) {
      return GuruItem.fromJson(Map<String, dynamic>.from(res.data as Map));
    }
    return g;
  }

  /// Menghapus data guru berdasarkan [id] melalui endpoint DELETE /guru/{id}.
  Future<void> delete(int id) async {
    final res = await ApiClient.instance.delete('/guru/$id');
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal menghapus data guru');
    }
  }

  /// Mengambil daftar nama mata pelajaran unik dari endpoint GET /mata-pelajaran
  /// untuk mengisi pilihan dropdown pada form Tambah/Edit Guru.
  Future<List<String>> fetchMapel() async {
    final res = await ApiClient.instance.get('/mata-pelajaran');
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal memuat daftar mata pelajaran');
    }
    final data = res.data;
    // Ambil list mentah baik langsung berupa List maupun di dalam key 'mata_pelajaran'.
    final rawList = data is List
        ? data
        : (data is Map && data['mata_pelajaran'] is List
            ? data['mata_pelajaran'] as List
            : null);
    if (rawList != null) {
      return rawList
          .map((e) {
            if (e is Map) {
              // Prioritaskan field 'nama_mapel', jika kosong pakai 'name'.
              final namaMapel = (e['nama_mapel'] ?? '').toString().trim();
              final name = (e['name'] ?? '').toString().trim();
              return namaMapel.isNotEmpty ? namaMapel : name;
            }
            return e?.toString().trim() ?? '';
          })
          // Saring nama kosong lalu hilangkan duplikat menggunakan toSet().
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
    }
    return [];
  }
}
