import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../detail_serc/search_screen.dart';
import 'admin_theme.dart';

// ============================================================================
// DAFTAR PENGGUNA (mahasiswa terdaftar)
// ============================================================================
class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final AppStore _store = AppStore.instance;
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AppUser> get _list {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _store.allUsers;
    return _store.allUsers.where((u) {
      return u.name.toLowerCase().contains(q) ||
          u.nim.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.prodi.toLowerCase().contains(q);
    }).toList();
  }

  Widget _avatar(AppUser u, double size) {
    // avatarImage = foto pilihan terbaru, atau foto dari server (foto_url).
    final image = u.avatarImage;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AdminColors.tint,
      backgroundImage: image,
      onBackgroundImageError: image == null ? null : (_, _) {},
      child: image == null
          ? Icon(Icons.person_rounded,
              size: size * 0.55, color: AdminColors.navy)
          : null,
    );
  }

  void _openDetail(AppUser u) {
    final items = _store.allItems.where((i) => i.ownerNim == u.nim).toList();
    final claims = _store.claimsOf(u.nim);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Center(child: _avatar(u, 72)),
            const SizedBox(height: 10),
            Center(
              child: Text(
                u.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.text,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _row(Icons.badge_rounded, 'NIM', u.nim),
            _row(Icons.email_rounded, 'Email', u.email),
            _row(Icons.school_rounded, 'Prodi', u.prodi),
            const SizedBox(height: 12),
            AdminActionButton(
              label: 'Reset Password',
              icon: Icons.lock_reset_rounded,
              color: AdminColors.gold,
              compact: true,
              onPressed: () => _resetPassword(sheetContext, u),
            ),
            const SizedBox(height: 8),
            AdminActionButton(
              label: u.diblokir ? 'Aktifkan Kembali Akun' : 'Blokir Akun',
              icon: u.diblokir ? Icons.lock_open_rounded : Icons.block_rounded,
              color: u.diblokir ? AdminColors.green : AdminColors.red,
              compact: true,
              onPressed: () => _blokir(sheetContext, u),
            ),
            const SizedBox(height: 8),
            AdminActionButton(
              label: 'Hapus Akun',
              icon: Icons.delete_forever_rounded,
              color: AdminColors.red,
              filled: true,
              compact: true,
              onPressed: () => _hapus(sheetContext, u),
            ),
            if (u.diblokir) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  (u.alasanBlokir ?? '').isEmpty
                      ? 'Akun ini sedang diblokir.'
                      : 'Akun diblokir. Alasan: ${u.alasanBlokir}',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFFB91C1C),
                  ),
                ),
              ),
            ],
            const Divider(color: AdminColors.border, height: 28),
            Text(
              'Laporan (${items.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AdminColors.text,
              ),
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              const Text('Belum membuat laporan.',
                  style: TextStyle(fontSize: 12, color: AdminColors.muted))
            else
              for (final i in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AdminCard(
                    padding: const EdgeInsets.all(10),
                    child: AdminItemTile(
                      i,
                      // Tutup sheet pengguna dulu, lalu buka detail laporan
                      onTap: () {
                        Navigator.pop(sheetContext);
                        showAdminItemSheet(this.context, i.id);
                      },
                    ),
                  ),
                ),
            const SizedBox(height: 14),
            Text(
              'Klaim (${claims.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AdminColors.text,
              ),
            ),
            const SizedBox(height: 10),
            if (claims.isEmpty)
              const Text('Belum mengajukan klaim.',
                  style: TextStyle(fontSize: 12, color: AdminColors.muted))
            else
              for (final c in claims)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AdminCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AdminColors.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        adminClaimBadge(c),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  /// Admin mengatur password baru untuk mahasiswa yang lupa sandi.
  Future<void> _resetPassword(BuildContext host, AppUser u) async {
    final baru = await showDialog<String>(
      context: host,
      builder: (_) => _ResetPasswordDialog(user: u, store: _store),
    );
    if (baru == null || !host.mounted) return;

    await showDialog<void>(
      context: host,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Password Direset',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Berikan password ini kepada ${u.name} (NIM ${u.nim}). '
              'Dia juga menerima notifikasi untuk segera menggantinya.',
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AdminColors.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(
                baru,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                  color: AdminColors.navy,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: baru)),
            child: const Text('Salin'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.navy),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  /// Blokir / aktifkan kembali akun mahasiswa.
  Future<void> _blokir(BuildContext host, AppUser u) async {
    final akanBlokir = !u.diblokir;
    final ok = await showDialog<bool>(
      context: host,
      builder: (_) => _KonfirmasiAdminDialog(
        title: akanBlokir ? 'Blokir Akun?' : 'Aktifkan Kembali Akun?',
        message: akanBlokir
            ? '${u.name} (NIM ${u.nim}) tidak akan bisa masuk ke aplikasi '
                'sampai akunnya diaktifkan kembali. Laporan dan datanya '
                'tetap tersimpan.'
            : '${u.name} (NIM ${u.nim}) akan bisa masuk ke aplikasi lagi.',
        confirmLabel: akanBlokir ? 'Blokir' : 'Aktifkan',
        danger: akanBlokir,
        askReason: akanBlokir,
        onSubmit: (sandi, alasan) => _store.blokirPengguna(
          nim: u.nim,
          blokir: akanBlokir,
          adminPassword: sandi,
          alasan: alasan.isEmpty ? null : alasan,
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (host.mounted) Navigator.pop(host); // tutup kartu detail
    adminSnack(
      context,
      akanBlokir
          ? 'Akun ${u.name} diblokir.'
          : 'Akun ${u.name} diaktifkan kembali.',
      color: akanBlokir ? null : AdminColors.green,
    );
  }

  /// Hapus akun mahasiswa beserta semua datanya.
  Future<void> _hapus(BuildContext host, AppUser u) async {
    final ok = await showDialog<bool>(
      context: host,
      builder: (_) => _KonfirmasiAdminDialog(
        title: 'Hapus Akun Permanen?',
        message: 'Akun ${u.name} (NIM ${u.nim}) beserta SEMUA laporan, klaim, '
            'dan notifikasinya akan dihapus permanen dan tidak bisa '
            'dikembalikan. Jika hanya ingin menutup akses, pilih Blokir Akun.',
        confirmLabel: 'Hapus',
        danger: true,
        askReason: false,
        onSubmit: (sandi, _) =>
            _store.hapusPengguna(nim: u.nim, adminPassword: sandi),
      ),
    );
    if (ok != true || !mounted) return;
    if (host.mounted) Navigator.pop(host);
    adminSnack(context, 'Akun ${u.name} dihapus.');
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AdminColors.muted),
          const SizedBox(width: 12),
          Text(label,
              style: const TextStyle(fontSize: 12, color: AdminColors.muted)),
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

  @override
  Widget build(BuildContext context) {
    final wide = adminIsWide(context);

    return Scaffold(
      backgroundColor: AdminColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final list = _list;
            return AdminBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminPageHeader(
                    'Pengguna',
                    '${_store.allUsers.length} mahasiswa terdaftar',
                  ),
                  const SizedBox(height: 14),
                  AdminSearchField(
                    controller: _search,
                    hint: 'Cari nama, NIM, email, atau prodi...',
                    onChanged: () => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: list.isEmpty
                        ? adminEmpty(
                            Icons.groups_rounded,
                            'Pengguna tidak ditemukan',
                          )
                        : ListView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 24),
                            children: [
                              adminColumns(
                                [for (final u in list) _userCard(u)],
                                wide: wide,
                                gap: 10,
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

  Widget _userCard(AppUser u) {
    final reports = _store.reportCountOf(u.nim);
    final claims = _store.claimsOf(u.nim).length;
    return AdminCard(
      onTap: () => _openDetail(u),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _avatar(u, 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'NIM ${u.nim} • ${u.prodiShort}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5, color: AdminColors.muted),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    adminChip('$reports laporan', AdminColors.primary),
                    adminChip('$claims klaim', AdminColors.gold),
                    if (u.diblokir) adminChip('Diblokir', AdminColors.red),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AdminColors.muted),
        ],
      ),
    );
  }
}

// ============================================================================
// DIALOG RESET PASSWORD (punya controller sendiri, dibuang dengan aman)
// ============================================================================
class _ResetPasswordDialog extends StatefulWidget {
  final AppUser user;
  final AppStore store;
  const _ResetPasswordDialog({required this.user, required this.store});

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final TextEditingController _admin = TextEditingController();
  late final TextEditingController _baru = TextEditingController(
    text: 'bsi${1000 + Random().nextInt(9000)}',
  );
  bool _showAdmin = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _admin.dispose();
    _baru.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await widget.store.adminResetPassword(
      nim: widget.user.nim,
      adminPassword: _admin.text,
      newPassword: _baru.text.trim(),
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, _baru.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Reset Password',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Atur password baru untuk ${widget.user.name} '
              '(NIM ${widget.user.nim}). Pastikan orangnya hadir dan '
              'identitasnya sudah dicek.',
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _admin,
              obscureText: !_showAdmin,
              decoration: InputDecoration(
                labelText: 'Password admin (konfirmasi)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _showAdmin = !_showAdmin),
                  icon: Icon(
                    _showAdmin
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _baru,
              decoration: InputDecoration(
                labelText: 'Password baru pengguna',
                helperText: 'Minimal 6 karakter',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminColors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          style: FilledButton.styleFrom(backgroundColor: AdminColors.navy),
          child: Text(_saving ? 'Memproses...' : 'Reset'),
        ),
      ],
    );
  }
}

// ============================================================================
// DIALOG KONFIRMASI ADMIN (minta password admin; opsional alasan)
// ============================================================================
class _KonfirmasiAdminDialog extends StatefulWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final bool danger;
  final bool askReason;

  /// Mengembalikan pesan error, atau null jika berhasil.
  final Future<String?> Function(String adminPassword, String reason) onSubmit;

  const _KonfirmasiAdminDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.onSubmit,
    this.danger = false,
    this.askReason = false,
  });

  @override
  State<_KonfirmasiAdminDialog> createState() => _KonfirmasiAdminDialogState();
}

class _KonfirmasiAdminDialogState extends State<_KonfirmasiAdminDialog> {
  final TextEditingController _sandi = TextEditingController();
  final TextEditingController _alasan = TextEditingController();
  bool _show = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _sandi.dispose();
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (_sandi.text.isEmpty) {
      setState(() => _error = 'Masukkan password admin.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await widget.onSubmit(_sandi.text, _alasan.text.trim());
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final warna = widget.danger ? AdminColors.red : AdminColors.navy;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.message, style: const TextStyle(fontSize: 13, height: 1.5)),
            const SizedBox(height: 16),
            if (widget.askReason) ...[
              TextField(
                controller: _alasan,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Alasan (opsional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _sandi,
              obscureText: !_show,
              decoration: InputDecoration(
                labelText: 'Password admin (konfirmasi)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _show = !_show),
                  icon: Icon(
                    _show
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminColors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          style: FilledButton.styleFrom(backgroundColor: warna),
          child: Text(_saving ? 'Memproses...' : widget.confirmLabel),
        ),
      ],
    );
  }
}