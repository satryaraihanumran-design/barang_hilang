import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart';
import '../ui/login_screen.dart';
import 'admin_theme.dart';

// ============================================================================
// AKUN ADMIN
// ============================================================================
class AdminAccountPage extends StatelessWidget {
  const AdminAccountPage({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Keluar Akun?',
      message: 'Kamu akan keluar dan kembali ke halaman masuk.',
      confirmText: 'Keluar',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    AppStore.instance.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AppStore.instance.user;

    return Scaffold(
      backgroundColor: AdminColors.bg,
      body: SafeArea(
        child: AdminBody(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const AdminPageHeader('Akun', 'Informasi akun Satpam / Admin'),
            const SizedBox(height: 20),
            AdminCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: AdminColors.tint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 40,
                      color: AdminColors.navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  adminChip('ADMIN', AdminColors.navy),
                  const SizedBox(height: 18),
                  const Divider(color: AdminColors.border),
                  _infoRow(Icons.badge_rounded, 'ID Akun', user.nim),
                  _infoRow(Icons.email_rounded, 'Email', user.email),
                  _infoRow(Icons.shield_rounded, 'Peran', user.prodi),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text(
                  'Keluar',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminColors.red,
                  side: const BorderSide(color: AdminColors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AdminColors.muted),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AdminColors.muted),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AdminColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}