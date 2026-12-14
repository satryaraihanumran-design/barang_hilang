import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/laporan.dart';

class LaporanService {
  final supabase = Supabase.instance.client;
  final String bucket = 'foto-laporan';

  static Null get berubah => null;

  // READ
  Future<List<Laporan>> getLaporan({
    String? status,
    bool selesai = false,
  }) async {
    var query = supabase.from('laporan').select().eq('selesai', selesai);
    if (status != null) {
      query = query.eq('status', status);
    }
    final response = await query.order('id', ascending: false);
    return response.map((item) => Laporan.fromJson(item)).toList();
  }

  // READ SEMUA (untuk admin) + nama pelapor
  Future<List<({Laporan laporan, String pelapor})>> getSemuaLaporan() async {
    final response = await supabase
        .from('laporan')
        .select('*, pengguna(nama)')
        .order('id', ascending: false);

    return response.map((m) {
      final p = m['pengguna'];
      final nama = (p is Map ? p['nama'] as String? : null) ?? '-';
      return (laporan: Laporan.fromJson(m), pelapor: nama);
    }).toList();
  }

  // UPLOAD FOTO (bucket hanya menerima JPEG/WebP, maks 500 KB)
  Future<Map<String, String>> uploadFoto(
    Uint8List bytes,
    String fileName,
  ) async {
    final isWebp = fileName.toLowerCase().endsWith('.webp');
    final ext = isWebp ? 'webp' : 'jpg';
    final path = '${DateTime.now().microsecondsSinceEpoch}.$ext';

    await supabase.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            upsert: false,
            contentType: isWebp ? 'image/webp' : 'image/jpeg',
          ),
        );

    final url = supabase.storage.from(bucket).getPublicUrl(path);
    return {'url': url, 'path': path};
  }

  // CREATE
  Future<void> tambahLaporan({
    required int penggunaId,
    required String judul,
    required String kategori,
    required String status,
    required String lokasi,
    required String deskripsi,
    String? noHp,
    String? linkDrive,
    Uint8List? fotoBytes,
    String? fileName,
  }) async {
    String? fotoUrl;
    String? fotoPath;

    if (fotoBytes != null && fileName != null) {
      final foto = await uploadFoto(fotoBytes, fileName);
      fotoUrl = foto['url'];
      fotoPath = foto['path'];
    }

    await supabase.from('laporan').insert({
      'pengguna_id': penggunaId,
      'judul': judul,
      'kategori': kategori,
      'status': status,
      'lokasi': lokasi,
      'deskripsi': deskripsi,
      'no_hp': noHp,
      'link_drive': linkDrive,
      'foto_url': fotoUrl,
      'foto_path': fotoPath,
    });
  }

  // UPDATE
  Future<void> editLaporan({
    required Laporan laporan,
    required String judul,
    required String kategori,
    required String status,
    required String lokasi,
    required String deskripsi,
    String? noHp,
    String? linkDrive,
    Uint8List? fotoBytes,
    String? fileName,
  }) async {
    String? fotoUrl = laporan.fotoUrl;
    String? fotoPath = laporan.fotoPath;

    if (fotoBytes != null && fileName != null) {
      final foto = await uploadFoto(fotoBytes, fileName);
      fotoUrl = foto['url'];
      fotoPath = foto['path'];
    }

    await supabase.from('laporan').update({
      'judul': judul,
      'kategori': kategori,
      'status': status,
      'lokasi': lokasi,
      'deskripsi': deskripsi,
      'no_hp': noHp,
      'link_drive': linkDrive,
      'foto_url': fotoUrl,
      'foto_path': fotoPath,
    }).eq('id', laporan.id);

    // hapus foto lama kalau diganti
    if (fotoBytes != null && laporan.fotoPath != null) {
      await hapusFoto(laporan.fotoPath!);
    }
  }

  // TANDAI SELESAI (barang sudah kembali)
  Future<void> tandaiSelesai(Laporan laporan) async {
    await supabase.from('laporan').update({
      'selesai': true,
      'tanggal_selesai': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', laporan.id);
  }

  // DELETE
  Future<void> hapusLaporan(Laporan laporan) async {
    await supabase.from('laporan').delete().eq('id', laporan.id);
    if (laporan.fotoPath != null) {
      await hapusFoto(laporan.fotoPath!);
    }
  }

  // HAPUS FOTO
  Future<void> hapusFoto(String path) async {
    await supabase.storage.from(bucket).remove([path]);
  }

  Future<void> ubahStatus(Laporan l, String status) async {}

  Future<Object?> jumlahPengguna() async {
    final response = await supabase.from('pengguna').select('id');
    return response.length;
  }
}