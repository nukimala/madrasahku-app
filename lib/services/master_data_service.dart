import '../models/kelas_model.dart'; // Model data kelas untuk permintaan API.
import '../models/mapel_model.dart'; // Model data mata pelajaran untuk permintaan API.
import 'api_client.dart'; // Klien bersama untuk komunikasi dengan server.

// Menyediakan operasi API untuk data referensi kelas dan mata pelajaran.
class MasterDataService {
  // Cegah pembuatan instance dari luar kelas.
  MasterDataService._();
  // Gunakan satu instance layanan selama aplikasi berjalan.
  static final MasterDataService instance = MasterDataService._();

  /// Mengambil daftar kelas dari server.
  Future<List<KelasItem>> fetchKelas() async {
    // Minta data kelas dari endpoint API.
    final res = await ApiClient.instance.get('/kelas');
    if (!res.success) {
      // Lemparkan error agar pemanggil dapat menampilkan kegagalan.
      throw Exception(res.errorMessage ?? 'Gagal memuat data kelas');
    }
    if (res.data is List) {
      // Ubah setiap objek JSON menjadi model kelas.
      return (res.data as List)
          .whereType<Map>()
          .map((e) => KelasItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    // Kembalikan daftar kosong jika respons tidak berisi daftar.
    return [];
  }

  /// Membuat kelas baru di server dan mengembalikan data hasilnya.
  Future<KelasItem> createKelas(KelasItem k) async {
    // Kirim data kelas dalam format JSON.
    final res = await ApiClient.instance.post('/kelas', body: k.toJson());
    if (!res.success) {
      // Lemparkan error jika server menolak pembuatan kelas.
      throw Exception(res.errorMessage ?? 'Gagal menambahkan kelas');
    }
    if (res.data is Map) {
      // Gunakan data balasan server jika tersedia.
      return KelasItem.fromJson(Map<String, dynamic>.from(res.data as Map));
    }
    // Gunakan kembali objek masukan jika respons tidak menyertakan objek.
    return k;
  }

  /// Memperbarui kelas berdasarkan ID dan mengembalikan data hasilnya.
  Future<KelasItem> updateKelas(int id, KelasItem k) async {
    // Kirim perubahan kelas ke endpoint berdasarkan ID.
    final res = await ApiClient.instance.put('/kelas/$id', body: k.toJson());
    if (!res.success) {
      // Lemparkan error jika server menolak perubahan kelas.
      throw Exception(res.errorMessage ?? 'Gagal memperbarui kelas');
    }
    if (res.data is Map) {
      // Gunakan data terbaru dari server jika tersedia.
      return KelasItem.fromJson(Map<String, dynamic>.from(res.data as Map));
    }
    // Gunakan kembali data yang dikirim jika respons tidak menyertakan objek.
    return k;
  }

  /// Menghapus kelas dari server berdasarkan ID.
  Future<void> deleteKelas(int id) async {
    // Kirim permintaan hapus untuk kelas yang dipilih.
    final res = await ApiClient.instance.delete('/kelas/$id');
    if (!res.success) {
      // Lemparkan error agar pemanggil mengetahui penghapusan gagal.
      throw Exception(res.errorMessage ?? 'Gagal menghapus kelas');
    }
  }

  /// Mengambil daftar mata pelajaran dari server.
  Future<List<MapelItem>> fetchMapel() async {
    // Minta data mata pelajaran dari endpoint API.
    final res = await ApiClient.instance.get('/mata-pelajaran');
    if (!res.success) {
      // Lemparkan error agar pemanggil dapat menampilkan kegagalan.
      throw Exception(res.errorMessage ?? 'Gagal memuat mata pelajaran');
    }
    if (res.data is List) {
      // Ubah setiap objek JSON menjadi model mata pelajaran.
      return (res.data as List)
          .whereType<Map>()
          .map((e) => MapelItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    // Kembalikan daftar kosong jika respons tidak berisi daftar.
    return [];
  }

  /// Membuat mata pelajaran baru dan mengembalikan data hasil dari server.
  Future<MapelItem> createMapel(MapelItem m) async {
    // Kirim data mata pelajaran dalam format JSON.
    final res = await ApiClient.instance.post('/mata-pelajaran', body: m.toJson());
    if (!res.success) {
      // Lemparkan error jika server menolak pembuatan mata pelajaran.
      throw Exception(res.errorMessage ?? 'Gagal menambahkan mata pelajaran');
    }
    if (res.data is Map) {
      // Gunakan data balasan server jika tersedia.
      return MapelItem.fromJson(Map<String, dynamic>.from(res.data as Map));
    }
    // Gunakan kembali objek masukan jika respons tidak menyertakan objek.
    return m;
  }

  /// Memperbarui mata pelajaran berdasarkan ID.
  Future<MapelItem> updateMapel(int id, MapelItem m) async {
    // Kirim perubahan mata pelajaran ke endpoint berdasarkan ID.
    final res = await ApiClient.instance.put('/mata-pelajaran/$id', body: m.toJson());
    if (!res.success) {
      // Lemparkan error jika server menolak perubahan mata pelajaran.
      throw Exception(res.errorMessage ?? 'Gagal memperbarui mata pelajaran');
    }
    if (res.data is Map) {
      // Gunakan data terbaru dari server jika tersedia.
      return MapelItem.fromJson(Map<String, dynamic>.from(res.data as Map));
    }
    // Gunakan kembali data yang dikirim jika respons tidak menyertakan objek.
    return m;
  }

  /// Menghapus mata pelajaran dari server berdasarkan ID.
  Future<void> deleteMapel(int id) async {
    // Kirim permintaan hapus untuk mata pelajaran yang dipilih.
    final res = await ApiClient.instance.delete('/mata-pelajaran/$id');
    if (!res.success) {
      // Lemparkan error agar pemanggil mengetahui penghapusan gagal.
      throw Exception(res.errorMessage ?? 'Gagal menghapus mata pelajaran');
    }
  }
}
