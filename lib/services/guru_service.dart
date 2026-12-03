import '../models/guru_model.dart';
import 'api_client.dart';

class GuruService {
  Future<List<GuruItem>> fetchAll({String? keyword, String? mapel}) async {
    final queryParams = <String, String>{};
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['q'] = keyword.trim();
    }
    if (mapel != null && mapel.trim().isNotEmpty) {
      queryParams['bidang_studi'] = mapel.trim();
    }

    final res = await ApiClient.instance.get(
      '/guru',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );

    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal memuat data guru');
    }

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

  Future<GuruItem> create(GuruItem g) async {
    final res = await ApiClient.instance.post('/guru', body: g.toJson());
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal menambahkan data guru');
    }
    if (res.data is Map) {
      return GuruItem.fromJson(Map<String, dynamic>.from(res.data as Map));
    }
    return g;
  }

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

  Future<void> delete(int id) async {
    final res = await ApiClient.instance.delete('/guru/$id');
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal menghapus data guru');
    }
  }

  Future<List<String>> fetchMapel() async {
    final res = await ApiClient.instance.get('/mata-pelajaran');
    if (!res.success) {
      throw Exception(res.errorMessage ?? 'Gagal memuat daftar mata pelajaran');
    }
    final data = res.data;
    final rawList = data is List
        ? data
        : (data is Map && data['mata_pelajaran'] is List
            ? data['mata_pelajaran'] as List
            : null);
    if (rawList != null) {
      return rawList
          .map((e) {
            if (e is Map) {
              final namaMapel = (e['nama_mapel'] ?? '').toString().trim();
              final name = (e['name'] ?? '').toString().trim();
              return namaMapel.isNotEmpty ? namaMapel : name;
            }
            return e?.toString().trim() ?? '';
          })
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
    }
    return [];
  }
}
