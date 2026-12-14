import 'package:flutter/material.dart';

import '../detail_serc/detail_report_screen.dart';
import '../detail_serc/search_screen.dart';

/// Daftar "Riwayat Klaim" milik pengguna yang sedang login.
/// Tinggal dipasang di layar Profil:  const RiwayatKlaimSection()
///
/// - Menampilkan semua klaim yang pernah diajukan, terbaru di atas
/// - Status: Menunggu / Disetujui / Ditolak / Selesai (+ alasan jika ditolak)
/// - Ketuk kartu -> buka detail barang
/// - Otomatis ter-update saat admin menyetujui / menolak klaim
class RiwayatKlaimSection extends StatelessWidget {
  const RiwayatKlaimSection({super.key});

  static const Color _text = Color(0xFF0F1F3D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFDBE7FB);

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final claims = store.myClaims;

        if (claims.isEmpty) return _empty();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final c in claims)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _card(context, c),
              ),
          ],
        );
      },
    );
  }

  Widget _empty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: const Column(
        children: [
          Icon(Icons.verified_user_outlined, size: 46, color: Color(0xFF94A3B8)),
          SizedBox(height: 10),
          Text(
            'Belum ada klaim barang',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _muted,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Klaim barang temuan akan muncul di sini.',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, ClaimModel c) {
    final item = c.item;
    final approved = c.status == kClaimApproved;
    final rejected = c.status == kClaimRejected;

    final label = approved
        ? (item.isResolved ? 'Selesai' : 'Disetujui')
        : rejected
            ? 'Ditolak'
            : 'Menunggu';
    final color = approved
        ? const Color(0xFF10B981)
        : rejected
            ? const Color(0xFFEF4444)
            : const Color(0xFFF59E0B);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailReportScreen(item: item)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ItemImage(item: item, width: 55, height: 55),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: _text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Diajukan ${formatDate(c.createdAt)}',
                        style: const TextStyle(fontSize: 11, color: _muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            if (approved && !item.isResolved) ...[
              const SizedBox(height: 10),
              _info(
                Icons.info_outline_rounded,
                'Klaim disetujui. Ambil barang di Pos Satpam dan bawa KTM.',
                const Color(0xFF047857),
                const Color(0xFFECFDF5),
              ),
            ],
            if (rejected && (c.note ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              _info(
                Icons.info_outline_rounded,
                'Alasan: ${c.note}',
                const Color(0xFFB91C1C),
                const Color(0xFFFEF2F2),
              ),
            ],
            if (c.status == kClaimPending) ...[
              const SizedBox(height: 10),
              _info(
                Icons.hourglass_top_rounded,
                'Menunggu verifikasi Satpam/Admin.',
                const Color(0xFFB45309),
                const Color(0xFFFFFBEB),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String text, Color fg, Color bg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11.5, height: 1.4, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}