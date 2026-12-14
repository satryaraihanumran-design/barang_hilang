import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart';
import '../main_navigation_screen.dart';

/// Tab Notifikasi (di sebelah kanan tombol Lapor).
/// Notifikasi otomatis ditandai terbaca saat kamu meninggalkan tab ini.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final AppStore _store = AppStore.instance;
  bool _wasHere = false;

  @override
  void initState() {
    super.initState();
    AppNav.tab.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    AppNav.tab.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    final here = AppNav.tab.value == 2;
    if (_wasHere && !here) _store.markAllRead();
    _wasHere = here;
  }

  IconData _iconFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('ditemukan')) return Icons.travel_explore_rounded;
    if (t.contains('klaim')) return Icons.verified_user_rounded;
    if (t.contains('laporan')) return Icons.description_rounded;
    if (t.contains('sandi')) return Icons.lock_rounded;
    if (t.contains('selamat datang')) return Icons.waving_hand_rounded;
    if (t.contains('tips')) return Icons.shield_rounded;
    return Icons.notifications_active_rounded;
  }

  String _timeText(DateTime t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '${formatDate(t)} • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final list = _store.myNotifications;
            final unread = _store.unreadCount;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Notifikasi',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0B2A6F),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      if (unread > 0)
                        TextButton.icon(
                          onPressed: _store.markAllRead,
                          icon: const Icon(Icons.done_all_rounded, size: 16),
                          label: const Text(
                            'Tandai dibaca',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    unread > 0
                        ? '$unread notifikasi belum dibaca'
                        : 'Semua notifikasi sudah dibaca',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: list.isEmpty
                        ? const _EmptyState()
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 24),
                            itemCount: list.length,
                            separatorBuilder: (context, i) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) =>
                                _buildTile(list[i]),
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

  Widget _buildTile(AppNotification n) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: n.isRead ? Colors.white : const Color(0xFFEEF4FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: n.isRead ? const Color(0xFFDBE7FB) : const Color(0xFFBFD3F8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _iconFor(n.title),
              size: 18,
              color: const Color(0xFF1D4ED8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        n.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F1F3D),
                        ),
                      ),
                    ),
                    if (!n.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  n.body,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _timeText(n.time),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 48,
            color: Color(0xFF94A3B8),
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada notifikasi',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}