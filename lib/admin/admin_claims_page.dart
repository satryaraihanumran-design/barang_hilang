import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart';
import 'admin_theme.dart';

// ============================================================================
// VERIFIKASI KLAIM
// ============================================================================
class AdminClaimsPage extends StatefulWidget {
  const AdminClaimsPage({super.key});

  @override
  State<AdminClaimsPage> createState() => _AdminClaimsPageState();
}

class _AdminClaimsPageState extends State<AdminClaimsPage> {
  final AppStore _store = AppStore.instance;
  final TextEditingController _search = TextEditingController();
  String _status = kClaimPending;

  static const _tabs = {
    kClaimPending: 'Menunggu',
    kClaimApproved: 'Disetujui',
    kClaimRejected: 'Ditolak',
  };

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matchesQuery(ClaimModel c, String q) {
    if (q.isEmpty) return true;
    return c.item.title.toLowerCase().contains(q) ||
        c.claimerNim.toLowerCase().contains(q) ||
        _store.claimerName(c.claimerNim).toLowerCase().contains(q);
  }

  Future<void> _approve(ClaimModel c) async {
    final ok = await confirmDialog(
      context,
      title: 'Setujui Klaim?',
      message: 'Pastikan bukti sesuai dengan barang. Pemilik akan diminta '
          'datang ke Pos Satpam dan membawa KTM. Klaim lain untuk barang '
          'ini otomatis ditolak.',
      confirmText: 'Setujui',
    );
    if (!ok || !mounted) return;
    adminRun(
      context,
      () => _store.approveClaim(c.id),
      success: 'Klaim disetujui. Pemilik sudah diberi notifikasi.',
      successColor: AdminColors.green,
    );
  }

  Future<void> _reject(ClaimModel c) async {
    final reason = await adminReasonDialog(
      context,
      title: 'Tolak Klaim?',
      message: 'Pemilik klaim akan menerima notifikasi bahwa klaimnya '
          'ditolak.',
    );
    if (reason == null || !mounted) return; // dibatalkan
    adminRun(
      context,
      () => _store.rejectClaim(c.id, reason: reason),
      success: 'Klaim ditolak.',
    );
  }

  Future<void> _handOver(ClaimModel c) async {
    final ok = await confirmDialog(
      context,
      title: 'Serahkan Barang?',
      message: 'Pastikan KTM pemilik sudah dicek. Laporan akan ditandai '
          'selesai dan pemilik diberi notifikasi.',
      confirmText: 'Serahkan',
    );
    if (!ok || !mounted) return;
    adminRun(
      context,
      () => _store.handOverClaim(c.id),
      success: 'Barang diserahkan. Laporan selesai.',
      successColor: AdminColors.green,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = adminIsWide(context);

    return Scaffold(
      backgroundColor: AdminColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final q = _search.text.trim().toLowerCase();
            final all = _store.allClaims; // terbaru di atas
            final counts = {for (final k in _tabs.keys) k: 0};
            final list = <ClaimModel>[];
            for (final c in all) {
              if (!_matchesQuery(c, q)) continue;
              counts[c.status] = (counts[c.status] ?? 0) + 1;
              if (c.status == _status) list.add(c);
            }
            // Klaim disetujui yang belum diserahkan tampil paling atas
            if (_status == kClaimApproved) {
              list.sort((a, b) {
                final ra = a.item.isResolved ? 1 : 0;
                final rb = b.item.isResolved ? 1 : 0;
                return ra.compareTo(rb);
              });
            }

            return AdminBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AdminPageHeader(
                    'Verifikasi Klaim',
                    'Cocokkan bukti kepemilikan dengan barang',
                  ),
                  const SizedBox(height: 14),
                  AdminSearchField(
                    controller: _search,
                    hint: 'Cari barang, nama, atau NIM pengklaim...',
                    onChanged: () => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  AdminFilterBar(
                    options: {
                      for (final e in _tabs.entries) e.value: counts[e.key]!,
                    },
                    selected: _tabs[_status]!,
                    onSelected: (label) => setState(() {
                      _status =
                          _tabs.entries.firstWhere((e) => e.value == label).key;
                    }),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: list.isEmpty
                        ? adminEmpty(
                            Icons.fact_check_outlined,
                            'Belum ada klaim di kategori ini',
                          )
                        : ListView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 24),
                            children: [
                              adminColumns(
                                [for (final c in list) _claimCard(c)],
                                wide: wide,
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _claimCard(ClaimModel c) {
    final pending = c.status == kClaimPending;
    final item = c.item;

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => showAdminItemSheet(context, item.id),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                AdminThumb(item, size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Klaim untuk',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AdminColors.muted,
                        ),
                      ),
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                adminClaimBadge(c),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.person_rounded,
                  size: 15, color: AdminColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${_store.claimerName(c.claimerNim)} • NIM ${c.claimerNim}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 15, color: AdminColors.muted),
              const SizedBox(width: 6),
              Text(
                'Diajukan ${formatDate(c.createdAt)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AdminColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AdminColors.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bukti kepemilikan',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  c.proof,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AdminColors.text,
                  ),
                ),
              ],
            ),
          ),
          if (c.status == kClaimRejected &&
              c.note != null &&
              c.note!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 15, color: AdminColors.red),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Alasan: ${c.note}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AdminColors.red,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (item.hasDrive) ...[
            const SizedBox(height: 10),
            AdminActionButton(
              label: 'Buka Foto Lengkap (Drive)',
              icon: Icons.add_to_drive_rounded,
              color: AdminColors.primary,
              compact: true,
              onPressed: () => openExternalUrl(context, item.driveUrl!),
            ),
          ],
          if (c.status == kClaimApproved && !item.isResolved) ...[
            const SizedBox(height: 12),
            AdminActionButton(
              label: 'Barang Sudah Diserahkan',
              icon: Icons.handshake_rounded,
              filled: true,
              onPressed: () => _handOver(c),
            ),
          ],
          if (pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AdminActionButton(
                    label: 'Tolak',
                    color: AdminColors.red,
                    onPressed: () => _reject(c),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AdminActionButton(
                    label: 'Setujui',
                    color: AdminColors.green,
                    filled: true,
                    onPressed: () => _approve(c),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}