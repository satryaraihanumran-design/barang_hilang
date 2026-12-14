import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart'; // confirmDialog
import '../models/laporan.dart';
import '../services/laporan_service.dart';
import 'admin_theme.dart';

/// Aksi admin untuk satu laporan (data Supabase): ubah status & hapus.
/// Dipakai bersama oleh Dashboard dan halaman Laporan, supaya perilakunya
/// sama di mana pun admin menekannya.
class AdminReportActions {
  AdminReportActions._();

  static final LaporanService _service = LaporanService();

  static const _statusList = ['Hilang', 'Ditemukan', 'Selesai'];

  static bool _sedangStatus(Laporan l, String s) =>
      s == 'Selesai' ? l.selesai : (!l.selesai && l.status == s);

  static Future<void> ubahStatus(
    BuildContext context,
    Laporan l,
    String status,
  ) async {
    final ok = await confirmDialog(
      context,
      title: 'Tandai $status?',
      message: status == 'Selesai'
          ? 'Laporan "${l.judul}" akan ditandai selesai '
              '(barang sudah kembali ke pemiliknya).'
          : 'Status laporan "${l.judul}" akan diubah menjadi $status.',
      confirmText: 'Ya',
    );
    if (!ok || !context.mounted) return;
    try {
      if (status == 'Selesai') {
        await _service.tandaiSelesai(l);
      } else {
        await _service.ubahStatus(l, status);
      }
      if (!context.mounted) return;
      adminSnack(context, 'Status diubah menjadi $status.',
          color: AdminColors.green);
    } catch (e) {
      if (!context.mounted) return;
      adminSnack(context, 'Gagal mengubah status: $e', color: AdminColors.red);
    }
  }

  static Future<void> hapus(BuildContext context, Laporan l) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus Laporan?',
      message: 'Laporan "${l.judul}" akan dihapus permanen.',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await _service.hapusLaporan(l);
      if (!context.mounted) return;
      adminSnack(context, 'Laporan dihapus.');
    } catch (e) {
      if (!context.mounted) return;
      adminSnack(context, 'Gagal menghapus: $e', color: AdminColors.red);
    }
  }

  /// Menu aksi: Tandai Hilang / Ditemukan / Selesai + Hapus.
  /// [labeled] true -> tombol teks "Kelola", false -> ikon titik tiga.
  static Widget menu(BuildContext context, Laporan l, {bool labeled = false}) {
    return PopupMenuButton<String>(
      tooltip: 'Kelola laporan',
      onSelected: (v) {
        if (v == 'hapus') {
          hapus(context, l);
        } else {
          ubahStatus(context, l, v);
        }
      },
      itemBuilder: (_) => [
        for (final s in _statusList)
          if (!_sedangStatus(l, s))
            PopupMenuItem(value: s, child: Text('Tandai $s')),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'hapus',
          child: Text('Hapus', style: TextStyle(color: AdminColors.red)),
        ),
      ],
      child: labeled
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.tune_rounded, size: 18, color: AdminColors.navy),
                  SizedBox(width: 6),
                  Text(
                    'Kelola',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.navy,
                    ),
                  ),
                ],
              ),
            )
          : const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.more_vert_rounded, color: AdminColors.muted),
            ),
    );
  }
}