import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart';
import 'admin_theme.dart';

// ============================================================================
// DASHBOARD
// ============================================================================
class AdminDashboardPage extends StatelessWidget {
  final VoidCallback onOpenClaims;
  final VoidCallback onOpenReports;
  const AdminDashboardPage({
    super.key,
    required this.onOpenClaims,
    required this.onOpenReports,
  });

  static const _months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
    'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];
  static const _days = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
  ];

  String _today() {
    final n = DateTime.now();
    return '${_days[n.weekday - 1]}, ${n.day} ${_months[n.month - 1]} ${n.year}';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final wide = adminIsWide(context);

    return Scaffold(
      backgroundColor: AdminColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final pending = store.pendingClaimCount;
            final all = store.allItems;
            final recent = all.take(wide ? 6 : 5).toList();
            final total = all.length;
            final resolved = store.resolvedCount;
            final rate = total == 0 ? 0.0 : resolved / total;
            final noEvidence = store.itemsWithoutEvidenceCount;

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                AdminBody(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _welcome(store, pending),
                      const SizedBox(height: 16),
                      _stats(store, wide),
                      const SizedBox(height: 16),
                      if (pending > 0) ...[
                        _alert(
                          icon: Icons.pending_actions_rounded,
                          color: AdminColors.gold,
                          bg: const Color(0xFFFFF7E6),
                          border: const Color(0xFFFDE2A6),
                          text: '$pending klaim menunggu verifikasi',
                          action: 'Tinjau',
                          onTap: onOpenClaims,
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (noEvidence > 0) ...[
                        _alert(
                          icon: Icons.image_not_supported_outlined,
                          color: AdminColors.primary,
                          bg: const Color(0xFFEFF6FF),
                          border: const Color(0xFFBFD3F8),
                          text: '$noEvidence laporan aktif tanpa foto & '
                              'link Drive',
                          action: 'Lihat',
                          onTap: onOpenReports,
                        ),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 6),
                      wide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _recent(recent),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 2,
                                  child: _summary(store, rate, total),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _summary(store, rate, total),
                                const SizedBox(height: 18),
                                _recent(recent),
                              ],
                            ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _welcome(AppStore store, int pending) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AdminColors.navyDeep, AdminColors.navy],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Panel Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _today(),
                  style: const TextStyle(
                    color: Color(0xFFCBD5F5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (pending > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$pending perlu tindakan',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stats(AppStore store, bool wide) {
    final cards = <Widget>[
      AdminStatCard(
        icon: Icons.search_off_rounded,
        color: AdminColors.red,
        value: store.lostCount,
        label: 'Barang Hilang',
        hint: 'aktif',
      ),
      AdminStatCard(
        icon: Icons.inventory_2_rounded,
        color: AdminColors.primary,
        value: store.foundCount,
        label: 'Ditemukan',
        hint: 'menunggu pemilik',
      ),
      AdminStatCard(
        icon: Icons.check_circle_rounded,
        color: AdminColors.green,
        value: store.resolvedCount,
        label: 'Selesai',
        hint: 'sudah kembali',
      ),
      AdminStatCard(
        icon: Icons.groups_rounded,
        color: AdminColors.gold,
        value: store.totalUsers,
        label: 'Pengguna',
        hint: 'mahasiswa terdaftar',
      ),
    ];

    if (wide) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }
    return Column(
      children: [
        Row(children: [
          Expanded(child: cards[0]),
          const SizedBox(width: 12),
          Expanded(child: cards[1]),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: cards[2]),
          const SizedBox(width: 12),
          Expanded(child: cards[3]),
        ]),
      ],
    );
  }

  Widget _alert({
    required IconData icon,
    required Color color,
    required Color bg,
    required Color border,
    required String text,
    required String action,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AdminColors.text,
              ),
            ),
          ),
          TextButton(
            onPressed: onTap,
            child: Text(
              action,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recent(List<ItemModel> recent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Laporan Terbaru',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.text,
                ),
              ),
            ),
            TextButton(
              onPressed: onOpenReports,
              child: const Text(
                'Semua',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (recent.isEmpty)
          AdminCard(
            child: adminEmpty(Icons.inbox_rounded, 'Belum ada laporan'),
          )
        else
          for (final i in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AdminCard(
                padding: const EdgeInsets.all(12),
                child: AdminItemTile(i),
              ),
            ),
      ],
    );
  }

  Widget _summary(AppStore store, double rate, int total) {
    final lost = store.lostCount;
    final found = store.foundCount;
    final resolved = store.resolvedCount;

    Widget bar(String label, int v, Color c) {
      final frac = total == 0 ? 0.0 : v / total;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminColors.muted,
                    ),
                  ),
                ),
                Text(
                  '$v',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: frac,
                minHeight: 7,
                color: c,
                backgroundColor: c.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      );
    }

    return AdminCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Laporan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AdminColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tingkat penyelesaian ${(rate * 100).round()}% dari $total laporan',
            style: const TextStyle(fontSize: 11.5, color: AdminColors.muted),
          ),
          const SizedBox(height: 14),
          bar('Hilang (aktif)', lost, AdminColors.red),
          bar('Ditemukan (aktif)', found, AdminColors.primary),
          bar('Selesai', resolved, AdminColors.green),
          const Divider(color: AdminColors.border, height: 22),
          Row(
            children: [
              const Icon(Icons.add_to_drive_rounded,
                  size: 18, color: AdminColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${store.itemsWithDriveCount} laporan menyertakan link '
                  'Google Drive',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}