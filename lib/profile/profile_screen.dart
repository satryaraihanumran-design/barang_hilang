import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../detail_serc/search_screen.dart';

import '../detail_serc/detail_report_screen.dart';
import '../ui/login_screen.dart';

// ============================================================================
// PALET WARNA TEMA PREMIUM ELEGAN
// ============================================================================
class _AppColors {
  static const Color navyDark = Color(0xFF071432);
  static const Color navy = Color(0xFF0B2A6F);
  static const Color primary = Color(0xFF1D4ED8);
  static const Color gold = Color(0xFFF59E0B);
  static const Color tint = Color(0xFFF0F5FF);
  static const Color background = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color success = Color(0xFF10B981);
}

/// Layar penuh untuk melihat foto profil (cubit untuk zoom).
class _AvatarViewerScreen extends StatelessWidget {
  final ImageProvider image;
  final String name;
  const _AvatarViewerScreen({required this.image, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ),
      body: InteractiveViewer(
        minScale: 1,
        maxScale: 4,
        child: Center(
          child: Image(
            image: image,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 64,
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final AppStore _store = AppStore.instance;
  late TabController _tabController;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --------------------------------------------------------------------------
  // AKSI
  // --------------------------------------------------------------------------
  void _openDetail(ItemModel item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailReportScreen(item: item)),
    );
  }

  Future<void> _onReportAction(String action, ItemModel item) async {
    switch (action) {
      case 'detail':
        _openDetail(item);
        break;
      case 'resolve':
        {
        final ok = await confirmDialog(
          context,
          title: 'Tandai Selesai?',
          message: 'Laporan "${item.title}" akan ditandai selesai.',
          confirmText: 'Ya, Selesai',
        );
        if (!ok || !mounted) return;
        _store.resolveItem(item.id);
        showSnack(context, 'Laporan ditandai selesai', color: _AppColors.success);
        break;
        }
      case 'delete':
        {
        final ok = await confirmDialog(
          context,
          title: 'Hapus Laporan?',
          message: 'Laporan "${item.title}" akan dihapus permanen.',
          confirmText: 'Hapus',
          danger: true,
        );
        if (!ok || !mounted) return;
        _store.deleteItem(item.id);
        showSnack(context, 'Laporan dihapus');
        break;
        }
    }
  }

  // ---- FOTO PROFIL ---------------------------------------------------------
  /// Ketuk foto -> tampil penuh (bisa di-zoom). Jika belum punya foto,
  /// langsung buka menu untuk menambah foto.
  void _viewPhoto() {
    final image = _store.user.avatarImage;
    if (image == null) {
      _showPhotoOptions();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _AvatarViewerScreen(
          image: image,
          name: _store.user.name,
        ),
      ),
    );
  }

  void _showPhotoOptions() {
    final hasPhoto = _store.user.avatarImage != null;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Foto Profil',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: _AppColors.primary,
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_rounded,
                  color: _AppColors.primary,
                ),
                title: const Text('Ambil dengan Kamera'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              if (hasPhoto)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFEF4444),
                  ),
                  title: const Text(
                    'Hapus Foto',
                    style: TextStyle(color: Color(0xFFEF4444)),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _removePhoto();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final Uint8List bytes;
    final String name;
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (image == null) return; // dibatalkan
      bytes = await image.readAsBytes();
      name = image.name;
    } catch (e) {
      debugPrint('Gagal ambil foto profil ($source): $e');
      if (!mounted) return;
      final detail = e.toString();
      showSnack(
        context,
        source == ImageSource.camera
            ? 'Kamera tidak tersedia atau izin ditolak. Coba pilih dari Galeri.'
            : 'Gagal memilih gambar: '
                '${detail.length > 120 ? detail.substring(0, 120) : detail}',
        color: Colors.redAccent,
      );
      return;
    }
    if (!mounted) return;
    await _savePhoto(bytes, name);
  }

  Future<void> _removePhoto() async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus Foto Profil?',
      message: 'Foto profil akan dihapus dan diganti ikon bawaan.',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!ok || !mounted) return;
    await _savePhoto(null, null);
  }

  Future<void> _savePhoto(Uint8List? bytes, String? name) async {
    setState(() => _uploadingPhoto = true);
    String? error;
    try {
      error = await _store.updateProfilePhoto(bytes, fileName: name);
    } catch (e) {
      debugPrint('Simpan foto profil gagal: $e');
      error = 'Gagal menyimpan foto: $e';
    }
    if (!mounted) return;
    setState(() => _uploadingPhoto = false);
    showSnack(
      context,
      error ??
          (bytes == null ? 'Foto profil dihapus' : 'Foto profil diperbarui'),
      color: error == null ? _AppColors.success : Colors.redAccent,
    );
  }

  Future<void> _logout() async {
    final ok = await confirmDialog(
      context,
      title: 'Keluar Akun?',
      message: 'Kamu akan keluar dan kembali ke halaman masuk.',
      confirmText: 'Keluar',
      danger: true,
    );
    if (!ok || !mounted) return;
    _store.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _changePassword() async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (changed == true && mounted) {
      showSnack(
        context,
        'Kata sandi berhasil diganti',
        color: _AppColors.success,
      );
    }
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 12, bottom: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Pengaturan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _AppColors.navyDark,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.lock_outline_rounded,
                  color: _AppColors.primary,
                ),
                title: const Text('Ganti Kata Sandi'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _changePassword();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.info_outline_rounded,
                  color: _AppColors.primary,
                ),
                title: const Text('Tentang Aplikasi'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showAboutDialog(
                    context: context,
                    applicationName: 'Lost & Found BSI',
                    applicationVersion: '1.0.0',
                    children: const [
                      Text(
                        'Portal barang hilang dan ditemukan untuk mahasiswa dan staf BSI Cengkareng.',
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // BUILD
  // --------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) => _buildScaffold(),
    );
  }

  Widget _buildScaffold() {
    final user = _store.user;
    final myItems = _store.myItems;
    final myClaims = _store.myClaims;

    return Scaffold(
      backgroundColor: _AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Profil Saya',
          style: TextStyle(
            color: _AppColors.navyDark,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: _AppColors.navy),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // 1. KARTU PROFIL MAHASISWA UTAMA
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: _AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: _AppColors.navy.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _uploadingPhoto ? null : _viewPhoto,
                    child: Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [_AppColors.navy, _AppColors.gold],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 40,
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                              radius: 37,
                              backgroundColor: _AppColors.tint,
                              backgroundImage: user.avatarImage,
                              child: _uploadingPhoto
                                  ? const SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : (user.avatarImage == null
                                      ? const Icon(
                                          Icons.person_rounded,
                                          size: 45,
                                          color: _AppColors.primary,
                                        )
                                      : null),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _uploadingPhoto ? null : _showPhotoOptions,
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: _AppColors.primary,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ketuk foto untuk melihat • ketuk ikon kamera untuk mengubah',
                    style: TextStyle(fontSize: 10.5, color: _AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _AppColors.navyDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'NIM: ${user.nim} • ${user.prodiShort}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _AppColors.tint,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Text(
                      'Mahasiswa Aktif BSI Cengkareng',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _AppColors.primary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Divider(color: _AppColors.border, height: 1),
                  const SizedBox(height: 16),

                  // RINGKASAN STATISTIK PROFIL (otomatis dari data)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildProfileStat('${myItems.length}', 'Laporan'),
                      Container(width: 1, height: 25, color: _AppColors.border),
                      _buildProfileStat('${_store.myResolvedCount}', 'Selesai'),
                      Container(width: 1, height: 25, color: _AppColors.border),
                      _buildProfileStat('${myClaims.length}', 'Klaim'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. TAB RIWAYAT
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _AppColors.border),
              ),
              child: TabBar(
                controller: _tabController,
                onTap: (_) => setState(() {}),
                indicatorColor: _AppColors.primary,
                labelColor: _AppColors.primary,
                unselectedLabelColor: _AppColors.textMuted,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
                tabs: const [
                  Tab(text: 'Laporan Saya'),
                  Tab(text: 'Riwayat Klaim'),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ISI TAB (tinggi menyesuaikan jumlah data)
            _buildTabContent(myItems, myClaims),

            const SizedBox(height: 12),

            // 3. MENU PENGATURAN LAINNYA
            _buildMenuOption(
              Icons.headset_mic_outlined,
              'Pusat Bantuan WhatsApp',
              () => openWhatsApp(
                context,
                message:
                    'Halo Admin, saya ${user.name} (NIM ${user.nim}) butuh bantuan terkait aplikasi Lost & Found BSI.',
              ),
            ),
            _buildMenuOption(
              Icons.lock_outline_rounded,
              'Keamanan & Kata Sandi',
              _changePassword,
            ),
            _buildMenuOption(
              Icons.logout_rounded,
              'Keluar Akun',
              _logout,
              isDanger: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(List<ItemModel> myItems, List<ClaimModel> myClaims) {
    switch (_tabController.index) {
      case 0:
        if (myItems.isEmpty) {
          return _emptyState(
            Icons.assignment_outlined,
            'Belum ada laporan. Ketuk tombol "Lapor" untuk membuat laporan.',
          );
        }
        return Column(children: myItems.map(_buildReportCard).toList());
      default:
        if (myClaims.isEmpty) {
          return _emptyState(
            Icons.verified_user_outlined,
            'Belum ada klaim barang dilakukan.',
          );
        }
        return Column(children: myClaims.map(_buildClaimCard).toList());
    }
  }

  Widget _emptyState(IconData icon, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 36, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _AppColors.textMuted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _AppColors.border),
      );

  Widget _buildReportCard(ItemModel item) {
    final isSelesai = item.isResolved;
    return GestureDetector(
      onTap: () => _openDetail(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: _cardDecoration,
        child: Row(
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
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: _AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.location} • ${item.date}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: _AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _statusChip(
              item.isRejected ? 'Ditolak' : (isSelesai ? 'Selesai' : 'Proses'),
              item.isRejected
                  ? Colors.red
                  : (isSelesai ? _AppColors.success : _AppColors.gold),
            ),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.more_vert_rounded,
                size: 18,
                color: _AppColors.textMuted,
              ),
              onSelected: (v) => _onReportAction(v, item),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'detail', child: Text('Lihat Detail')),
                if (!item.isResolved)
                  const PopupMenuItem(
                    value: 'resolve',
                    child: Text('Tandai Selesai'),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Hapus Laporan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClaimCard(ClaimModel claim) {
    return GestureDetector(
      onTap: () => _openDetail(claim.item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: _cardDecoration,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ItemImage(item: claim.item, width: 55, height: 55),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    claim.item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: _AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Diajukan ${formatDate(claim.createdAt)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: _AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _statusChip(
              claim.status == kClaimApproved
                  ? (claim.item.isResolved ? 'Selesai' : 'Disetujui')
                  : claim.status == kClaimRejected
                      ? 'Ditolak'
                      : 'Menunggu',
              claim.status == kClaimApproved
                  ? const Color(0xFF10B981)
                  : claim.status == kClaimRejected
                      ? const Color(0xFFEF4444)
                      : _AppColors.gold,
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildProfileStat(String count, String label) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _AppColors.navyDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: _AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildMenuOption(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isDanger = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          icon,
          color: isDanger ? Colors.redAccent : _AppColors.primary,
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDanger ? Colors.redAccent : _AppColors.textDark,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isDanger ? Colors.redAccent : _AppColors.textMuted,
        ),
      ),
    );
  }
}

// ============================================================================
// DIALOG GANTI KATA SANDI
// ============================================================================
class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _oldController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final error = await AppStore.instance.changePassword(
      _oldController.text,
      _newController.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: _AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Ganti Kata Sandi',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: _AppColors.navyDark,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _oldController,
                obscureText: true,
                decoration: _decoration('Password lama'),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Password lama wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newController,
                obscureText: true,
                decoration: _decoration('Password baru'),
                validator: (v) => v == null || v.length < 6
                    ? 'Password minimal 6 karakter'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmController,
                obscureText: true,
                decoration: _decoration('Ulangi password baru'),
                validator: (v) =>
                    v != _newController.text ? 'Konfirmasi tidak cocok' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: _AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}