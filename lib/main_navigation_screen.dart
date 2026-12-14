import 'package:flutter/material.dart';

import 'tampilan_beranda/add_report_screen.dart';
import 'tampilan_beranda/home_screen.dart';
import 'profile/profile_screen.dart';
import 'detail_serc/search_screen.dart';
import 'notifikasi/notification_screen.dart';

/// Pengendali navigasi global sederhana, supaya layar mana pun (misal Beranda)
/// bisa memindah tab, contohnya saat kategori diketuk -> buka Pencarian.
class AppNav {
  AppNav._();

  /// Index halaman: 0 = Beranda, 1 = Pencarian, 2 = Notifikasi, 3 = Profil
  /// (tombol "Lapor" di tengah membuka layar baru, bukan tab).
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);

  /// Dinaikkan setiap kali ada permintaan membuka Pencarian dengan filter.
  static final ValueNotifier<int> searchRequest = ValueNotifier<int>(0);
  static String? pendingCategory;

  static void openSearch({String? category}) {
    pendingCategory = category;
    searchRequest.value++;
    tab.value = 1;
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  static const Color _navy = Color(0xFF1E2378);
  static const Color _inactive = Color(0xFF94A3B8);

  final List<Widget> _pages = const [
    HomeScreen(),
    SearchScreen(),
    NotificationScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    AppNav.tab.value = 0;
    AppNav.pendingCategory = null;
  }

  void _openAddReport() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddReportScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppNav.tab,
      builder: (context, index, _) {
        return PopScope(
          // Tombol back di tab selain Beranda -> kembali ke Beranda dulu
          canPop: index == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) AppNav.tab.value = 0;
          },
          child: Scaffold(
            body: IndexedStack(index: index, children: _pages),
            floatingActionButton: _ReportButton(onTap: _openAddReport),
            floatingActionButtonLocation: const _RaisedCenterDocked(),
            bottomNavigationBar: ListenableBuilder(
              listenable: AppStore.instance,
              builder: (context, _) => BottomAppBar(
                height: 70,
                padding: EdgeInsets.zero,
                color: Colors.white,
                surfaceTintColor: Colors.transparent,
                elevation: 16,
                shadowColor: _navy.withValues(alpha: 0.3),
                shape: const CircularNotchedRectangle(),
                notchMargin: 8,
                child: Row(
                  children: [
                    Expanded(
                      child: _NavItem(
                        icon: Icons.home_rounded,
                        outlineIcon: Icons.home_outlined,
                        label: 'Beranda',
                        selected: index == 0,
                        onTap: () => AppNav.tab.value = 0,
                      ),
                    ),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.search_rounded,
                        outlineIcon: Icons.search_rounded,
                        label: 'Pencarian',
                        selected: index == 1,
                        onTap: () => AppNav.tab.value = 1,
                      ),
                    ),
                    // Ruang untuk tombol Lapor di tengah
                    const Expanded(child: _CenterLabel()),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.notifications_rounded,
                        outlineIcon: Icons.notifications_none_rounded,
                        label: 'Notifikasi',
                        selected: index == 2,
                        badge: AppStore.instance.unreadCount,
                        onTap: () => AppNav.tab.value = 2,
                      ),
                    ),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.person_rounded,
                        outlineIcon: Icons.person_outline_rounded,
                        label: 'Profil',
                        selected: index == 3,
                        onTap: () => AppNav.tab.value = 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// POSISI TOMBOL: tengah, sedikit diangkat dari bar
// ============================================================================
class _RaisedCenterDocked extends FloatingActionButtonLocation {
  const _RaisedCenterDocked();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final base = FloatingActionButtonLocation.centerDocked.getOffset(
      scaffoldGeometry,
    );
    return Offset(base.dx, base.dy - 8);
  }
}

// ============================================================================
// TOMBOL LAPOR (gradasi, cincin putih, glow, efek tekan)
// ============================================================================
class _ReportButton extends StatefulWidget {
  final VoidCallback onTap;
  const _ReportButton({required this.onTap});

  @override
  State<_ReportButton> createState() => _ReportButtonState();
}

class _ReportButtonState extends State<_ReportButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Buat laporan barang',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4F5BE8), Color(0xFF1E2378)],
              ),
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E2378).withValues(alpha: 0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: const Color(0xFF4F5BE8).withValues(alpha: 0.25),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterLabel extends StatelessWidget {
  const _CenterLabel();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text(
          'Lapor',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E2378),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// ITEM NAVIGASI (ikon + label + badge)
// ============================================================================
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData outlineIcon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.outlineIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? _MainNavigationScreenState._navy
        : _MainNavigationScreenState._inactive;

    return InkResponse(
      onTap: onTap,
      radius: 36,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFEEF0FF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(selected ? icon : outlineIcon, color: color),
              ),
              if (badge > 0)
                Positioned(
                  top: -2,
                  right: 6,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}