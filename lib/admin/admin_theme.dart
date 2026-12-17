import 'package:flutter/material.dart';

import '../detail_serc/detail_report_screen.dart';
import '../detail_serc/item_photo.dart';
import '../detail_serc/search_screen.dart';

/// Tampilan Satpam / Admin Kampus. Gaya dan warnanya sengaja dibuat sama
/// dengan tampilan mahasiswa. Login demo: admin / admin123
class AdminColors {
  static const navy = Color(0xFF1E2378);
  static const navyDeep = Color(0xFF0B2A6F);
  static const primary = Color(0xFF1D4ED8);
  static const bg = Color(0xFFF4F8FF);
  static const border = Color(0xFFDBE7FB);
  static const text = Color(0xFF0F1F3D);
  static const muted = Color(0xFF64748B);
  static const subtle = Color(0xFF94A3B8);
  static const green = Color(0xFF10B981);
  static const red = Color(0xFFEF4444);
  static const gold = Color(0xFFF59E0B);
  static const tint = Color(0xFFEEF2FF);
}

// ============================================================================
// RESPONSIF
// ============================================================================
/// Lebar minimal untuk layout "desktop / tablet" (sidebar + tabel).
const double kAdminWide = 900;
const double kAdminMaxContent = 1180;

bool adminIsWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kAdminWide;

/// Membatasi lebar konten & memberi padding standar halaman admin.
class AdminBody extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AdminBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 0),
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kAdminMaxContent),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Bagi [children] menjadi 2 kolom pada layar lebar, 1 kolom pada layar sempit.
Widget adminColumns(List<Widget> children, {required bool wide, double gap = 12}) {
  if (!wide || children.length < 2) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          children[i],
        ],
      ],
    );
  }
  final left = <Widget>[];
  final right = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    (i.isEven ? left : right).add(children[i]);
  }
  Widget col(List<Widget> items) => Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            items[i],
          ],
        ],
      );
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: col(left)),
      SizedBox(width: gap),
      Expanded(child: col(right)),
    ],
  );
}

// ============================================================================
// NAVIGASI & FEEDBACK
// ============================================================================
void adminOpenDetail(BuildContext context, ItemModel item) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => DetailReportScreen(item: item)),
  );
}

void adminSnack(BuildContext context, String msg, {Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Menjalankan aksi store yang mengembalikan pesan error (null = sukses).
/// Semua exception ditangkap supaya UI tidak crash dan pesannya jelas.
void adminRun(
  BuildContext context,
  String? Function() action, {
  required String success,
  Color? successColor,
}) {
  String? error;
  try {
    error = action();
  } catch (e) {
    debugPrint('Aksi admin gagal: $e');
    error = 'Terjadi kesalahan. Silakan coba lagi.';
  }
  if (!context.mounted) return;
  if (error != null) {
    adminSnack(context, error, color: AdminColors.red);
  } else {
    adminSnack(context, success, color: successColor);
  }
}

/// Dialog alasan penolakan (opsional, maks. 200 karakter).
/// Mengembalikan null jika dibatalkan, atau teks alasan ('' jika kosong).
Future<String?> adminReasonDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Tolak',
  String hint = 'Alasan penolakan (opsional)',
  bool required = false,
}) {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: AdminColors.text,
        ),
      ),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AdminColors.muted,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: controller,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 12.5),
                filled: true,
                fillColor: AdminColors.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (v) {
                if (required && (v ?? '').trim().isEmpty) {
                  return 'Alasan wajib diisi';
                }
                if ((v ?? '').length > 200) return 'Maksimal 200 karakter';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            Navigator.pop(dialogContext, controller.text.trim());
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminColors.red,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(confirmText),
        ),
      ],
    ),
  );
}

// ============================================================================
// BADGE STATUS (satu gaya untuk semua status)
// ============================================================================
Widget adminChip(String text, Color color, {IconData? icon}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );

Color adminItemColor(ItemModel i) => i.isRejected
    ? AdminColors.muted
    : i.isResolved
        ? AdminColors.green
        : (i.status == 'Hilang' ? AdminColors.red : AdminColors.primary);

String adminItemLabel(ItemModel i) =>
    i.isRejected ? 'Ditolak' : (i.isResolved ? 'Selesai' : i.status);

Widget adminItemBadge(ItemModel i) =>
    adminChip(adminItemLabel(i), adminItemColor(i));

Color adminClaimColor(ClaimModel c) => switch (c.status) {
      kClaimApproved => AdminColors.green,
      kClaimRejected => AdminColors.red,
      _ => AdminColors.gold,
    };

String adminClaimLabel(ClaimModel c) => switch (c.status) {
      kClaimApproved => c.item.isResolved ? 'Diserahkan' : 'Disetujui',
      kClaimRejected => 'Ditolak',
      _ => 'Menunggu',
    };

Widget adminClaimBadge(ClaimModel c) =>
    adminChip(adminClaimLabel(c), adminClaimColor(c));

// ============================================================================
// KOMPONEN BERSAMA
// ============================================================================
BoxDecoration adminCardDeco() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AdminColors.border),
    );

class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: adminCardDeco(),
      child: child,
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: content,
    );
  }
}

class AdminPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  const AdminPageHeader(this.title, this.subtitle,
      {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.navyDeep,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: AdminColors.muted),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class AdminSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;
  const AdminSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12.5),
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AdminColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AdminColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AdminColors.navy, width: 1.5),
        ),
      ),
    );
  }
}

/// Baris chip filter dengan jumlah data. [options] = label -> jumlah.
class AdminFilterBar extends StatelessWidget {
  final Map<String, int> options;
  final String selected;
  final ValueChanged<String> onSelected;
  const AdminFilterBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final entries = options.entries.toList();
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: entries.length,
        separatorBuilder: (context, i) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final e = entries[i];
          final isSel = selected == e.key;
          return ChoiceChip(
            label: Text('${e.key} (${e.value})'),
            selected: isSel,
            onSelected: (_) => onSelected(e.key),
            selectedColor: AdminColors.navy,
            backgroundColor: Colors.white,
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isSel ? Colors.white : AdminColors.muted,
            ),
            side: const BorderSide(color: AdminColors.border),
          );
        },
      ),
    );
  }
}

class AdminStatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int value;
  final String label;
  final String? hint;
  const AdminStatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.text,
                    height: 1.1,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AdminColors.muted,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: color,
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

/// Tombol aksi konsisten: [filled] = tombol utama, selain itu outline.
class AdminActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final bool filled;
  final bool compact;
  final VoidCallback? onPressed;
  const AdminActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = AdminColors.navy,
    this.filled = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(compact ? 12 : 14),
    );
    final size = Size.fromHeight(compact ? 38 : 44);
    final text = Text(
      label,
      style: TextStyle(
        fontSize: compact ? 12 : 13.5,
        fontWeight: FontWeight.bold,
      ),
    );
    final ic = icon == null ? null : Icon(icon, size: compact ? 16 : 18);

    if (filled) {
      final style = ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: size,
        shape: shape,
      );
      return ic == null
          ? ElevatedButton(onPressed: onPressed, style: style, child: text)
          : ElevatedButton.icon(
              onPressed: onPressed, icon: ic, label: text, style: style);
    }
    final style = OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color),
      minimumSize: size,
      shape: shape,
    );
    return ic == null
        ? OutlinedButton(onPressed: onPressed, style: style, child: text)
        : OutlinedButton.icon(
            onPressed: onPressed, icon: ic, label: text, style: style);
  }
}

Widget adminEmpty(IconData icon, String text, {String? hint}) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AdminColors.subtle),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AdminColors.muted,
              ),
            ),
            if (hint != null) ...[
              const SizedBox(height: 4),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AdminColors.subtle),
              ),
            ],
          ],
        ),
      ),
    );

/// Thumbnail foto utama + penanda ada / tidaknya link Drive.
class AdminThumb extends StatelessWidget {
  final ItemModel item;
  final double size;
  const AdminThumb(this.item, {super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ItemImage(item: item, width: size, height: size),
        ),
        if (item.hasDrive)
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AdminColors.border),
              ),
              child: const Icon(
                Icons.add_to_drive_rounded,
                size: 12,
                color: AdminColors.primary,
              ),
            ),
          ),
      ],
    );
  }
}

class AdminItemTile extends StatelessWidget {
  final ItemModel item;
  final VoidCallback? onTap;
  const AdminItemTile(this.item, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () => showAdminItemSheet(context, item.id),
      borderRadius: BorderRadius.circular(14),
      child: Row(
        children: [
          AdminThumb(item),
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
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.location} • ${item.date}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AdminColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pelapor: ${item.reporterName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AdminColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          adminItemBadge(item),
        ],
      ),
    );
  }
}

// ============================================================================
// DETAIL LAPORAN UNTUK ADMIN (bottom sheet): 1 foto preview + link Drive
// ============================================================================
Future<void> showAdminItemSheet(BuildContext context, String itemId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 640),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _AdminItemSheet(itemId: itemId),
  );
}

class _AdminItemSheet extends StatelessWidget {
  final String itemId;
  const _AdminItemSheet({required this.itemId});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    // Mendengarkan store -> status di sheet ikut berubah setelah aksi
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final item = store.itemById(itemId);
        if (item == null) {
          return SizedBox(
            height: 200,
            child: adminEmpty(Icons.inbox_rounded, 'Laporan sudah dihapus'),
          );
        }
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scroll) =>
              _sheetBody(context, store, item, scroll),
        );
      },
    );
  }

  Widget _row(IconData icon, String label, String value) => Padding(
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

  Widget _sheetBody(
    BuildContext context,
    AppStore store,
    ItemModel item,
    ScrollController scroll,
  ) {
    final claimCount =
        store.allClaims.where((c) => c.item.id == item.id).length;

    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AdminColors.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 14),
        // 1 FOTO PREVIEW (ketuk = layar penuh)
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ItemPhoto(
            item: item,
            height: 220,
            overlays: [
              Positioned(
                top: 12,
                left: 12,
                child: adminItemBadge(item),
              ),
              if (!item.hasPhoto)
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: Center(
                    child: Text(
                      'Tidak ada foto utama',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // LINK GOOGLE DRIVE
        DriveLinkCard(url: item.driveUrl, showWhenEmpty: true),
        const SizedBox(height: 16),
        if (item.isRejected) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.block_rounded,
                    size: 16, color: AdminColors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (item.rejectReason ?? '').isEmpty
                        ? 'Laporan ini ditolak admin.'
                        : 'Ditolak admin. Alasan: ${item.rejectReason}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          item.title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AdminColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.category,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AdminColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        _row(Icons.location_on_rounded, 'Lokasi', item.location),
        _row(Icons.calendar_today_rounded, 'Tanggal', item.dateLong),
        _row(Icons.person_rounded, 'Pelapor',
            '${item.reporterName} (${item.ownerNim})'),
        _row(Icons.verified_user_rounded, 'Klaim masuk', '$claimCount'),
        const Divider(color: AdminColors.border, height: 24),
        const Text(
          'Deskripsi',
          style: TextStyle(fontSize: 11, color: AdminColors.muted),
        ),
        const SizedBox(height: 4),
        Text(
          item.description.isEmpty ? '-' : item.description,
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            color: AdminColors.text,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: item.isRejected
                  ? AdminActionButton(
                      label: 'Pulihkan',
                      icon: Icons.restore_rounded,
                      color: AdminColors.primary,
                      onPressed: () async {
                        final ok = await confirmDialog(
                          context,
                          title: 'Pulihkan Laporan?',
                          message: 'Penolakan dibatalkan dan laporan '
                              '"${item.title}" tampil kembali di katalog.',
                          confirmText: 'Pulihkan',
                        );
                        if (!ok || !context.mounted) return;
                        adminRun(
                          context,
                          () => store.restoreItem(item.id),
                          success: 'Laporan dipulihkan.',
                          successColor: AdminColors.green,
                        );
                      },
                    )
                  : AdminActionButton(
                      label: 'Tolak',
                      icon: Icons.block_rounded,
                      color: AdminColors.gold,
                      onPressed: item.isResolved
                          ? null
                          : () async {
                              final reason = await adminReasonDialog(
                                context,
                                title: 'Tolak Laporan?',
                                message: 'Gunakan jika isi laporan tidak '
                                    'jelas. Laporan disembunyikan dari '
                                    'katalog dan pelapor menerima alasannya '
                                    'lewat notifikasi.',
                                confirmText: 'Tolak',
                                hint: 'Alasan penolakan (wajib)',
                                required: true,
                              );
                              if (reason == null || !context.mounted) return;
                              adminRun(
                                context,
                                () => store.rejectItem(item.id, reason: reason),
                                success:
                                    'Laporan ditolak. Pelapor sudah diberi tahu.',
                              );
                            },
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AdminActionButton(
                label: 'Hapus',
                icon: Icons.delete_outline_rounded,
                color: AdminColors.red,
                onPressed: () async {
                  final reason = await adminReasonDialog(
                    context,
                    title: 'Hapus Laporan?',
                    message: 'Laporan "${item.title}" beserta klaimnya akan '
                        'dihapus permanen. Tulis alasannya, pelapor akan '
                        'menerimanya lewat notifikasi.',
                    confirmText: 'Hapus',
                    hint: 'Alasan penghapusan (wajib)',
                    required: true,
                  );
                  if (reason == null || !context.mounted) return;
                  final messenger = ScaffoldMessenger.of(context);
                  final error = store.deleteItem(item.id, reason: reason);
                  if (error != null) {
                    adminSnack(context, error, color: AdminColors.red);
                    return;
                  }
                  Navigator.pop(context);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Laporan dihapus.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: AdminActionButton(
            label: item.isResolved ? 'Sudah Selesai' : 'Tandai Selesai',
            icon: Icons.check_circle_outline_rounded,
            color: AdminColors.green,
            filled: true,
            onPressed: (item.isResolved || item.isRejected)
                ? null
                : () async {
                    final ok = await confirmDialog(
                      context,
                      title: 'Tandai Selesai?',
                      message: 'Laporan "${item.title}" akan ditandai '
                          'selesai. Klaim yang masih menunggu otomatis '
                          'ditutup.',
                      confirmText: 'Selesai',
                    );
                    if (!ok || !context.mounted) return;
                    adminRun(
                      context,
                      () => store.resolveItem(item.id),
                      success: 'Laporan ditandai selesai.',
                      successColor: AdminColors.green,
                    );
                  },
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => adminOpenDetail(context, item),
          icon: const Icon(Icons.open_in_full_rounded, size: 16),
          label: const Text('Lihat tampilan pengguna'),
        ),
      ],
    );
  }
}