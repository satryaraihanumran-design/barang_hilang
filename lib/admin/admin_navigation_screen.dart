import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart';
import 'admin_theme.dart';
import 'admin_dashboard_page.dart';
import 'admin_reports_page.dart';
import 'admin_claims_page.dart';
import 'admin_users_page.dart';
import 'admin_account_page.dart';

// ============================================================================
// NAVIGASI ADMIN
// Layar sempit  -> bottom navigation bar
// Layar lebar   -> sidebar (NavigationRail) di kiri
// ============================================================================
class AdminNavigationScreen extends StatefulWidget {
  const AdminNavigationScreen({super.key});

  @override
  State<AdminNavigationScreen> createState() => _AdminNavigationScreenState();
}

class _AdminNavigationScreenState extends State<AdminNavigationScreen> {
  int _tab = 0;

  static const _tabClaims = 2;

  late final List<Widget> _pages = [
    AdminDashboardPage(
      onOpenClaims: () => setState(() => _tab = _tabClaims),
      onOpenReports: () => setState(() => _tab = 1),
    ),
    const AdminReportsPage(),
    const AdminClaimsPage(),
    const AdminUsersPage(),
    const AdminAccountPage(),
  ];

  static const _items = <_NavSpec>[
    _NavSpec('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded),
    _NavSpec('Laporan', Icons.inventory_2_outlined, Icons.inventory_2_rounded),
    _NavSpec('Klaim', Icons.verified_user_outlined, Icons.verified_user_rounded),
    _NavSpec('Pengguna', Icons.groups_outlined, Icons.groups_rounded),
    _NavSpec('Akun', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  void _select(int i) => setState(() => _tab = i);

  Widget _badgeIcon(IconData icon, int index, int pending) {
    if (index != _tabClaims || pending == 0) return Icon(icon);
    return Badge(
      label: Text(pending > 9 ? '9+' : '$pending'),
      backgroundColor: AdminColors.red,
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = adminIsWide(context);

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final pending = AppStore.instance.pendingClaimCount;
          final body = IndexedStack(index: _tab, children: _pages);

          if (wide) {
            return Scaffold(
              backgroundColor: AdminColors.bg,
              body: Row(
                children: [
                  NavigationRail(
                    extended: MediaQuery.sizeOf(context).width >= 1100,
                    selectedIndex: _tab,
                    onDestinationSelected: _select,
                    backgroundColor: Colors.white,
                    indicatorColor: AdminColors.tint,
                    selectedIconTheme:
                        const IconThemeData(color: AdminColors.navy),
                    selectedLabelTextStyle: const TextStyle(
                      color: AdminColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                    unselectedIconTheme:
                        const IconThemeData(color: AdminColors.subtle),
                    unselectedLabelTextStyle:
                        const TextStyle(color: AdminColors.subtle),
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Icon(
                        Icons.admin_panel_settings_rounded,
                        color: AdminColors.navy,
                        size: 30,
                      ),
                    ),
                    destinations: [
                      for (var i = 0; i < _items.length; i++)
                        NavigationRailDestination(
                          icon: _badgeIcon(_items[i].icon, i, pending),
                          selectedIcon:
                              _badgeIcon(_items[i].selectedIcon, i, pending),
                          label: Text(_items[i].label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1, color: AdminColors.border),
                  Expanded(child: body),
                ],
              ),
            );
          }

          return Scaffold(
            body: body,
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: AdminColors.navy.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: _select,
                height: 66,
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                indicatorColor: AdminColors.tint,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  for (var i = 0; i < _items.length; i++)
                    NavigationDestination(
                      icon: _badgeIcon(_items[i].icon, i, pending),
                      selectedIcon:
                          _badgeIcon(_items[i].selectedIcon, i, pending),
                      label: _items[i].label,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NavSpec {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const _NavSpec(this.label, this.icon, this.selectedIcon);
}