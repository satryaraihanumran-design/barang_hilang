import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'edit_rejected_screen.dart';
import 'search_screen.dart';

import 'claim_item_screen.dart';
import 'item_photo.dart';

class DetailReportScreen extends StatelessWidget {
  final ItemModel item;

  const DetailReportScreen({super.key, required this.item});

  // Buka WhatsApp ke pelapor (atau ke Pos Satpam jika pelapor tidak mengisi nomor)
  Future<void> _openWhatsApp(BuildContext context) {
    return openWhatsApp(
      context,
      phone: item.contactPhone,
      message:
          'Halo, saya ingin bertanya terkait laporan barang "${item.title}" '
          'di lokasi ${item.location} pada aplikasi Lost & Found BSI.',
    );
  }

  // Buka aplikasi SMS ke pelapor (atau ke Pos Satpam jika pelapor tidak
  // mengisi nomor). Pesan sudah terisi, pengguna tinggal menekan Kirim.
  Future<void> _openSms(BuildContext context) async {
    final number = normalizePhone(item.contactPhone ?? kAdminPhone);
    final body = Uri.encodeComponent(
      'Halo, saya ingin bertanya terkait laporan barang "${item.title}" '
      'di lokasi ${item.location} (Lost & Found BSI).',
    );
    // Android memakai ?body=, iOS memakai &body=
    final sep = defaultTargetPlatform == TargetPlatform.iOS ? '&' : '?';
    final uri = Uri.parse('sms:+$number${sep}body=$body');

    var ok = false;
    try {
      ok = await launchUrl(uri);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      showSnack(
        context,
        'Aplikasi SMS tidak bisa dibuka di perangkat ini',
        color: Colors.redAccent,
      );
    }
  }

  Future<void> _markResolved(BuildContext context, AppStore store) async {
    final ok = await confirmDialog(
      context,
      title: 'Tandai Selesai?',
      message:
          'Pilih ini jika barang sudah kembali ke pemilik. Laporan akan '
          'dihapus dari katalog pencarian.',
      confirmText: 'Ya, Selesai',
    );
    if (!ok || !context.mounted) return;
    store.resolveItem(item.id);
    showSnack(
      context,
      'Laporan ditandai selesai',
      color: const Color(0xFF10B981),
    );
  }

  Future<void> _deleteReport(BuildContext context, AppStore store) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus Laporan?',
      message: 'Laporan "${item.title}" akan dihapus permanen.',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    store.deleteItem(item.id);
    messenger.showSnackBar(
      const SnackBar(content: Text('Laporan dihapus')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => _buildScaffold(context, store),
    );
  }

  Widget _buildScaffold(BuildContext context, AppStore store) {
    final isHilang = item.status == 'Hilang';
    final isMine = item.ownerNim == store.user.nim;
    final similar = store.similarTo(item);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: const Text(
          'Detail Laporan',
          style: TextStyle(
            color: Color(0xFF0F1F3D),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F1F3D)),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FOTO UTAMA (ketuk = layar penuh)
            ItemPhoto(
              item: item,
              height: 250,
              overlays: [
                Positioned(
                  top: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isHilang
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.status,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                if (item.isResolved)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F1F3D),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Selesai',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // INFORMASI BARANG
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.category.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D4ED8),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F1F3D),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // BANNER: laporan ditolak admin (terlihat oleh pelapor/admin)
                  if (item.isRejected) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.block_rounded,
                            size: 18,
                            color: Color(0xFFB91C1C),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              (item.rejectReason ?? '').isEmpty
                                  ? 'Laporan ini ditolak admin dan tidak '
                                      'tampil di katalog.'
                                  : 'Laporan ditolak admin dan tidak tampil '
                                      'di katalog.\nAlasan: ${item.rejectReason}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.5,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.ownerNim == AppStore.instance.user.nim) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditRejectedScreen(item: item),
                            ),
                          ),
                          icon: const Icon(Icons.edit_rounded, size: 18),
                          label: const Text('Perbaiki Laporan'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],

                  // LOKASI, TANGGAL, PELAPOR
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDBE7FB)),
                    ),
                    child: Column(
                      children: [
                        _infoRow(
                          Icons.location_on_rounded,
                          'Lokasi',
                          item.location,
                        ),
                        const Divider(height: 24),
                        _infoRow(
                          Icons.calendar_today_rounded,
                          'Tanggal Laporan',
                          item.dateLong,
                        ),
                        const Divider(height: 24),
                        _infoRow(
                          Icons.person_rounded,
                          'Dilaporkan oleh',
                          isMine ? '${item.reporterName} (kamu)' : item.reporterName,
                        ),
                      ],
                    ),
                  ),

                  if (item.hasDrive) ...[
                    const SizedBox(height: 16),
                    DriveLinkCard(url: item.driveUrl),
                  ],

                  const SizedBox(height: 16),

                  // DESKRIPSI
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDBE7FB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Deskripsi & Ciri-Ciri',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.description.isEmpty ? '-' : item.description,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: Color(0xFF0F1F3D),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // AKSI
                  ..._buildActions(
                    context,
                    store,
                    isMine || store.user.isAdmin,
                    isHilang,
                  ),

                  // LAPORAN MIRIP
                  if (similar.isNotEmpty && !item.isResolved) ...[
                    const SizedBox(height: 28),
                    Text(
                      isHilang
                          ? 'Mungkin Ini Barang yang Ditemukan'
                          : 'Mungkin Cocok dengan Laporan Kehilangan',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0B2A6F),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final s in similar) _similarTile(context, s),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActions(
    BuildContext context,
    AppStore store,
    bool isMine,
    bool isHilang,
  ) {
    // Laporan sudah selesai
    if (item.isResolved) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF10B981)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Laporan ini sudah selesai. Barang telah kembali ke pemiliknya.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF065F46)),
                ),
              ),
            ],
          ),
        ),
      ];
    }

    // Laporan milik sendiri -> kelola
    if (isMine) {
      return [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () => _markResolved(context, store),
            icon: const Icon(Icons.task_alt_rounded, color: Colors.white),
            label: Text(
              isHilang ? 'Barang Sudah Ketemu' : 'Barang Sudah Diambil Pemilik',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: () => _deleteReport(context, store),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text(
              'Hapus Laporan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFEF4444),
              side: const BorderSide(color: Color(0xFFEF4444)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ];
    }

    // Laporan orang lain
    final claimStatus = store.claimStatusFor(item.id);
    final alreadyClaimed = claimStatus != null;
    return [
      // Tombol klaim tampil di semua laporan milik orang lain
      // (disembunyikan hanya jika laporan sudah selesai).
      if (!item.isResolved || alreadyClaimed) ...[
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: alreadyClaimed
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ClaimItemScreen(item: item),
                      ),
                    ),
            icon: Icon(
              alreadyClaimed
                  ? (claimStatus == kClaimApproved
                      ? Icons.check_circle_rounded
                      : claimStatus == kClaimRejected
                          ? Icons.cancel_rounded
                          : Icons.hourglass_top_rounded)
                  : Icons.verified_user_rounded,
              color: Colors.white,
            ),
            label: Text(
              claimStatus == null
                  ? 'Ini Barang Saya (Klaim)'
                  : claimStatus == kClaimApproved
                      ? 'Klaim Disetujui - Ambil di Pos Satpam'
                      : claimStatus == kClaimRejected
                          ? 'Klaim Ditolak'
                          : 'Klaim Sedang Diverifikasi',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              disabledBackgroundColor: const Color(0xFF94A3B8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      // TOMBOL HUBUNGI VIA WA
      SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: () => _openWhatsApp(context),
          icon: const Icon(Icons.chat_rounded, color: Colors.white),
          label: const Text(
            'Hubungi Pelapor via WhatsApp',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        ),
      ),
      const SizedBox(height: 12),
      // TOMBOL HUBUNGI VIA SMS
      SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton.icon(
          onPressed: () => _openSms(context),
          icon: const Icon(Icons.sms_rounded),
          label: const Text(
            'Hubungi Pelapor via SMS',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF1D4ED8),
            side: const BorderSide(color: Color(0xFF1D4ED8), width: 1.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1D4ED8)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _similarTile(BuildContext context, ItemModel s) {
    final isHilang = s.status == 'Hilang';
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailReportScreen(item: s)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFDBE7FB)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ItemImage(item: s, width: 52, height: 52),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF0F1F3D),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${s.location} • ${s.date}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color:
                    isHilang ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                s.status,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}