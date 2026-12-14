import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // LOGIN -> mengembalikan data pengguna, atau null jika salah
  Future<Map<String, dynamic>?> masuk({
    required String identitas,
    required String sandi,
  }) async {
    final res = await _supabase.rpc(
      'masuk_pengguna',
      params: {
        'p_identitas': identitas.trim(),
        'p_sandi': sandi,
      },
    );

    if (res == null) return null;
    return Map<String, dynamic>.from(res as Map);
  }

  // DAFTAR
  Future<int> daftar({
    required String nim,
    required String nama,
    required String email,
    required String prodi,
    required String sandi,
  }) async {
    final res = await _supabase.rpc(
      'daftar_pengguna',
      params: {
        'p_nim': nim.trim(),
        'p_nama': nama.trim(),
        'p_email': email.trim(),
        'p_prodi': prodi.trim(),
        'p_sandi': sandi,
      },
    );

    return (res as num).toInt();
  }

  // UBAH SANDI
  Future<bool> ubahSandi({
    required int penggunaId,
    required String sandiLama,
    required String sandiBaru,
  }) async {
    final res = await _supabase.rpc(
      'ubah_sandi',
      params: {
        'p_id': penggunaId,
        'p_lama': sandiLama,
        'p_baru': sandiBaru,
      },
    );

    return res == true;
  }
}