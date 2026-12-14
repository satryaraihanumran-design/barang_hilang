/// Menyimpan data pengguna yang sedang login (hasil RPC masuk_pengguna).
/// Dipakai layar lain, mis. LaporanPage(penggunaId: Session.penggunaId).
class Session {
  static Map<String, dynamic>? user;

  static int get penggunaId => (user?['id'] as num?)?.toInt() ?? 0;
  static bool get isAdmin => user?['peran'] == 'admin';
  static String get nama => (user?['nama'] as String?) ?? '';

  static void clear() => user = null; // panggil saat logout
}