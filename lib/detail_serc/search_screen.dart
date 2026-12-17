import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import 'package:url_launcher/url_launcher.dart';

import 'detail_report_screen.dart';
import '../main_navigation_screen.dart';
import '../services/auth_service.dart';
import '../services/laporan_service.dart';
import '../services/session.dart';

// ============================================================================
// HELPER UMUM (kategori, tanggal, WhatsApp, dialog)
// ============================================================================
/// Nomor WhatsApp Pos Satpam / Admin (format internasional tanpa '+').
/// Dipakai sebagai kontak default jika pelapor tidak mengisi nomor WA.
const String kAdminPhone = '6285934554843';

class CategoryInfo {
  final String name;
  final IconData icon;
  const CategoryInfo(this.name, this.icon);
}

/// Daftar kategori tunggal untuk seluruh aplikasi
/// (beranda, pencarian, dan form laporan memakai daftar yang sama).
const List<CategoryInfo> kCategories = [
  CategoryInfo('Elektronik', Icons.devices_rounded),
  CategoryInfo('Dokumen', Icons.badge_outlined),
  CategoryInfo('Kunci', Icons.key_rounded),
  CategoryInfo('Aksesoris', Icons.backpack_outlined),
  CategoryInfo('Pakaian', Icons.checkroom_rounded),
  CategoryInfo('Lainnya', Icons.category_rounded),
];

IconData categoryIcon(String name) {
  for (final c in kCategories) {
    if (c.name.toLowerCase() == name.toLowerCase()) return c.icon;
  }
  return Icons.category_rounded;
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]}';

String formatDateLong(DateTime d) => '${formatDate(d)} ${d.year}';

/// Mengubah 0812xxx / 812xxx / +62812xxx menjadi 62812xxx.
String normalizePhone(String raw) {
  var p = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (p.startsWith('0')) {
    p = '62${p.substring(1)}';
  } else if (p.startsWith('8')) {
    p = '62$p';
  }
  return p;
}

Future<void> openWhatsApp(
  BuildContext context, {
  String? phone,
  required String message,
}) async {
  final number = normalizePhone(phone ?? kAdminPhone);
  final uri = Uri.parse(
    'https://wa.me/$number?text=${Uri.encodeComponent(message)}',
  );

  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }

  if (!ok && context.mounted) {
    showSnack(context, 'Gagal membuka WhatsApp', color: Colors.redAccent);
  }
}

void showSnack(BuildContext context, String message, {Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

// ----------------------------------------------------------------------------
// FOTO & LINK GOOGLE DRIVE
// Hemat kuota Supabase: tiap laporan hanya boleh 1 foto kecil. Foto detail
// disimpan pengguna di Google Drive dan cukup dibagikan lewat link.
// ----------------------------------------------------------------------------
/// Batas ukuran foto utama (setelah dikompres image_picker).
const int kMaxPhotoBytes = 500 * 1024; // 500 KB
const int kPhotoMaxDimension = 1024; // px, sisi terpanjang
const int kPhotoQuality = 70; // kualitas JPEG 0-100

/// Host yang dianggap tautan Google Drive / Google Photos yang sah.
const Set<String> kAllowedDriveHosts = {
  'drive.google.com',
  'docs.google.com',
  'photos.app.goo.gl',
  'photos.google.com',
};

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Menambahkan https:// bila pengguna menempel link tanpa skema.
/// Mengembalikan null jika kosong.
String? normalizeDriveUrl(String? raw) {
  final v = raw?.trim() ?? '';
  if (v.isEmpty) return null;
  final hasScheme = RegExp(r'^[a-z][a-z0-9+.\-]*://', caseSensitive: false);
  return hasScheme.hasMatch(v) ? v : 'https://$v';
}

/// Validator link Google Drive. Mengembalikan pesan error atau null jika valid.
String? validateDriveUrl(String? raw, {bool required = false}) {
  final v = raw?.trim() ?? '';
  if (v.isEmpty) return required ? 'Link Google Drive wajib diisi' : null;
  if (v.length > 300) return 'Link terlalu panjang (maks. 300 karakter)';
  if (RegExp(r'\s').hasMatch(v)) return 'Link tidak boleh mengandung spasi';

  final uri = Uri.tryParse(normalizeDriveUrl(v)!);
  if (uri == null || uri.host.isEmpty) return 'Format link tidak valid';
  if (uri.scheme != 'https') return 'Gunakan link yang diawali https://';

  final host = uri.host.toLowerCase();
  if (!kAllowedDriveHosts.contains(host)) {
    return 'Gunakan link Google Drive (drive.google.com)';
  }

  final path = uri.path;
  final pointsToTarget = host == 'photos.app.goo.gl' ||
      path.contains('/folders/') ||
      path.contains('/file/d/') ||
      uri.queryParameters.containsKey('id') ||
      (host != 'drive.google.com' && uri.pathSegments.length >= 2);
  if (!pointsToTarget) return 'Link harus mengarah ke folder / file tertentu';
  return null;
}

/// Membuka tautan di aplikasi / browser luar.
Future<void> openExternalUrl(BuildContext context, String url) async {
  final uri = Uri.tryParse(normalizeDriveUrl(url) ?? '');
  var ok = false;
  if (uri != null && uri.hasScheme) {
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    showSnack(context, 'Tautan tidak bisa dibuka', color: Colors.redAccent);
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0F1F3D),
        ),
      ),
      content: Text(
        message,
        style: const TextStyle(
          fontSize: 13,
          height: 1.5,
          color: Color(0xFF64748B),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: ElevatedButton.styleFrom(
            backgroundColor:
                danger ? const Color(0xFFEF4444) : const Color(0xFF1D4ED8),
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
  return result ?? false;
}

// ============================================================================
// MODEL DATA BARANG
// ============================================================================
/// Model laporan barang (hilang / ditemukan).
///
/// Penyimpanan foto sengaja dibatasi (hemat kuota Supabase):
///  - [imageBytes] / [imageUrl] : SATU foto utama saja (maks. [kMaxPhotoBytes]).
///  - [driveUrl]                : link folder Google Drive untuk foto detail.
class ItemModel {
  final String id;
  final String title;
  final String category;

  /// 'Hilang' atau 'Ditemukan'
  final String status;
  final String location;
  final String description;
  final DateTime createdAt;

  /// Foto utama dari internet (data contoh / URL publik Storage).
  final String? imageUrl;

  /// ...atau foto utama yang dipilih dari galeri/kamera (sudah dikompres).
  final Uint8List? imageBytes;

  /// Link Google Drive (folder/file) berisi dokumentasi foto lengkap.
  final String? driveUrl;

  /// Nomor WA pelapor (62xxx). Jika kosong, dipakai kontak admin.
  final String? contactPhone;

  final String ownerNim;
  final String reporterName;

  /// true jika barang sudah kembali ke pemilik / kasus selesai.
  bool isResolved;

  /// true jika laporan ditolak admin (isi tidak jelas). Laporan yang ditolak
  /// disembunyikan dari katalog; pelapor menerima alasannya lewat notifikasi.
  bool isRejected;
  String? rejectReason;

  ItemModel({
    required this.id,
    required this.title,
    required this.category,
    required this.status,
    required this.location,
    required this.description,
    required this.createdAt,
    required this.ownerNim,
    required this.reporterName,
    this.imageUrl,
    this.imageBytes,
    this.driveUrl,
    this.contactPhone,
    this.isResolved = false,
    this.isRejected = false,
    this.rejectReason,
  });

  bool get hasPhoto =>
      imageBytes != null || (imageUrl != null && imageUrl!.isNotEmpty);
  bool get hasDrive => driveUrl != null && driveUrl!.isNotEmpty;

  /// Laporan tanpa bukti sama sekali (tanpa foto dan tanpa link Drive).
  bool get lacksEvidence => !hasPhoto && !hasDrive;

  bool get isLost => status == 'Hilang';

  String get date => formatDate(createdAt);
  String get dateLong => formatDateLong(createdAt);
}

// ============================================================================
// DATA BERSAMA (akun, laporan, klaim, tersimpan, notifikasi)
// ============================================================================
// ============================================================================
// MODEL PENDUKUNG
// ============================================================================
class AppUser {
  /// id baris di tabel pengguna (Supabase).
  final int? dbId;
  final String name;
  final String nim;
  final String email;
  final String prodi;
  String password;

  /// true = akun Satpam/Admin (melihat tampilan admin).
  final bool isAdmin;

  /// Foto profil (dipilih dari galeri). null = pakai ikon bawaan.
  Uint8List? avatarBytes;

  /// Foto profil yang tersimpan di Supabase Storage (bucket foto-profil).
  String? fotoUrl;
  String? fotoPath;

  /// true = akun diblokir admin (tidak bisa masuk sampai diaktifkan kembali).
  bool diblokir;
  String? alasanBlokir;

  /// Foto untuk ditampilkan: hasil pilihan terbaru, atau foto dari server.
  ImageProvider? get avatarImage {
    if (avatarBytes != null) return MemoryImage(avatarBytes!);
    final url = fotoUrl;
    if (url != null && url.isNotEmpty) return NetworkImage(url);
    return null;
  }

  AppUser({
    this.dbId,
    this.fotoUrl,
    this.fotoPath,
    this.diblokir = false,
    this.alasanBlokir,
    required this.name,
    required this.nim,
    required this.email,
    required this.prodi,
    required this.password,
    this.isAdmin = false,
  });

  String get firstName {
    final parts = name.trim().split(' ');
    return parts.isEmpty || parts.first.isEmpty ? 'Mahasiswa' : parts.first;
  }

  /// "S1 Sistem Informasi" -> "Sistem Informasi"
  String get prodiShort {
    final parts = prodi.split(' ');
    return parts.length > 1 ? parts.sublist(1).join(' ') : prodi;
  }
}

const String kClaimPending = 'Menunggu Verifikasi';
const String kClaimApproved = 'Disetujui';
const String kClaimRejected = 'Ditolak';

class ClaimModel {
  final String id;
  final ItemModel item;
  final String proof;
  final String claimerNim;
  final DateTime createdAt;
  String status;

  /// Alasan penolakan dari admin (opsional).
  String? note;

  ClaimModel({
    required this.id,
    required this.item,
    required this.proof,
    required this.claimerNim,
    required this.createdAt,
    this.status = kClaimPending,
  });
}

class AppNotification {
  final String title;
  final String body;
  final DateTime time;

  /// null = untuk semua pengguna
  final String? userNim;
  bool isRead;

  AppNotification({
    required this.title,
    required this.body,
    required this.time,
    this.userNim,
    this.isRead = false,
  });
}

// ============================================================================
// STORE UTAMA
// Semua layar membaca data dari sini, jadi laporan baru / klaim / simpan
// langsung muncul di Beranda, Pencarian, dan Profil.
//
// Data disinkronkan dengan Supabase: dimuat saat login (startSession),
// perubahan langsung tampil lalu disimpan ke server di latar belakang.
// ============================================================================
class AppStore extends ChangeNotifier {
  AppStore._();

  static final AppStore instance = AppStore._();

  /// Dipasang di MaterialApp(scaffoldMessengerKey: AppStore.messengerKey)
  /// supaya error penyimpanan di latar belakang bisa tampil sebagai snackbar.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static const String _bucket = 'foto-laporan';

  SupabaseClient get _db => Supabase.instance.client;

  final List<AppUser> _users = [];
  final List<ItemModel> _items = [];
  final List<ClaimModel> _claims = [];
  final List<AppNotification> _notifications = [];

  /// id laporan -> path file foto di Storage (untuk hapus foto saat delete).
  final Map<String, String> _photoPaths = {};

  AppUser? _currentUser;
  int _tmpCounter = 0;

  String _newTmpId(String prefix) => 'tmp_$prefix${_tmpCounter++}';
  bool _isTmp(String id) => id.startsWith('tmp_');

  static const String _msgTmp =
      'Data masih disimpan ke server, coba lagi sebentar.';

  // --------------------------------------------------------------------------
  // SESI & SINKRONISASI SUPABASE
  // --------------------------------------------------------------------------
  static final AppUser _guest = AppUser(
    name: 'Tamu',
    nim: '',
    email: '',
    prodi: '',
    password: '',
  );

  AppUser get user => _currentUser ?? _guest;
  bool get isLoggedIn => _currentUser != null;

  /// Dipanggil setelah login Supabase berhasil.
  /// [u] = hasil RPC masuk_pengguna (id, nim, nama, email, prodi, peran).
  Future<void> startSession(Map<String, dynamic> u) async {
    _currentUser = AppUser(
      dbId: (u['id'] as num).toInt(),
      name: u['nama'] as String,
      nim: u['nim'] as String,
      email: u['email'] as String,
      prodi: u['prodi'] as String,
      password: '',
      isAdmin: u['peran'] == 'admin',
      fotoUrl: u['foto_url'] as String?,
      fotoPath: u['foto_path'] as String?,
    );
    await refresh();
  }

  DateTime _date(dynamic v) =>
      DateTime.tryParse(v?.toString() ?? '')?.toLocal() ?? DateTime.now();

  String _errText(Object e) =>
      e is PostgrestException ? e.message : e.toString();

  void _toast(String msg) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  /// Memuat ulang semua data dari Supabase.
  Future<void> refresh() async {
    final me = _currentUser;
    final myId = me?.dbId;
    if (me == null || myId == null) return;

    try {
      // Kolom kata_sandi tidak boleh dipilih -> sebutkan kolomnya satu per satu
      final users = await _db
          .from('pengguna')
          .select('id, nim, nama, email, prodi, peran, foto_url, foto_path, '
              'diblokir, alasan_blokir');
      final laporan =
          await _db.from('laporan').select().order('created_at');
      final klaim = await _db.from('klaim').select().order('created_at');
      final notif = await _db
          .from('notifikasi')
          .select()
          .eq('pengguna_id', myId)
          .order('created_at');

      // ---- pengguna
      _users
        ..clear()
        ..addAll(users.map((r) => AppUser(
              dbId: (r['id'] as num).toInt(),
              name: r['nama'] as String,
              nim: r['nim'] as String,
              email: r['email'] as String,
              prodi: r['prodi'] as String,
              password: '',
              isAdmin: r['peran'] == 'admin',
              fotoUrl: r['foto_url'] as String?,
              fotoPath: r['foto_path'] as String?,
              diblokir: (r['diblokir'] as bool?) ?? false,
              alasanBlokir: r['alasan_blokir'] as String?,
            )));
      final byId = {for (final u in _users) u.dbId!: u};
      final current = byId[myId];
      if (current != null) {
        current.avatarBytes = me.avatarBytes;
        _currentUser = current;
      }

      // ---- laporan
      _items.clear();
      _photoPaths.clear();
      for (final r in laporan) {
        final owner = byId[(r['pengguna_id'] as num).toInt()];
        final id = '${r['id']}';
        _items.add(ItemModel(
          id: id,
          title: r['judul'] as String,
          category: r['kategori'] as String,
          status: r['status'] as String,
          location: r['lokasi'] as String,
          description: r['deskripsi'] as String,
          createdAt: _date(r['created_at']),
          ownerNim: owner?.nim ?? '',
          reporterName: owner?.name ?? 'Pengguna',
          imageUrl: r['foto_url'] as String?,
          driveUrl: r['link_drive'] as String?,
          contactPhone: r['no_hp'] as String?,
          isResolved: (r['selesai'] as bool?) ?? false,
          isRejected: (r['ditolak'] as bool?) ?? false,
          rejectReason: r['alasan_penolakan'] as String?,
        ));
        final path = r['foto_path'] as String?;
        if (path != null) _photoPaths[id] = path;
      }

      // ---- klaim
      final itemsById = {for (final i in _items) i.id: i};
      _claims.clear();
      for (final r in klaim) {
        final item = itemsById['${r['laporan_id']}'];
        if (item == null) continue;
        final claimer = byId[(r['pengguna_id'] as num).toInt()];
        _claims.add(
          ClaimModel(
            id: '${r['id']}',
            item: item,
            proof: r['bukti'] as String,
            claimerNim: claimer?.nim ?? '',
            createdAt: _date(r['created_at']),
            status: r['status'] as String,
          )..note = r['alasan_tolak'] as String?,
        );
      }

      // ---- notifikasi (milik pengguna yang login)
      _notifications
        ..clear()
        ..addAll(notif.map((r) => AppNotification(
              title: r['judul'] as String,
              body: r['isi'] as String,
              time: _date(r['created_at']),
              userNim: me.nim,
              isRead: (r['sudah_dibaca'] as bool?) ?? false,
            )));
      _notifications.sort((a, b) => b.time.compareTo(a.time));
    } catch (e) {
      debugPrint('Gagal memuat data: $e');
      _toast('Gagal memuat data dari server: ${_errText(e)}');
    }
    notifyListeners();
  }

  /// Menjalankan penyimpanan di latar belakang. Jika gagal: tampilkan
  /// pesan lalu muat ulang data dari server agar tampilan kembali benar.
  Future<void> _run(String label, Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      debugPrint('$label gagal: $e');
      _toast('$label gagal disimpan ke server: ${_errText(e)}');
      await refresh();
    }
  }

  int? _dbIdOf(String nim) => _users.where((u) => u.nim == nim).firstOrNull?.dbId;

  // --------------------------------------------------------------------------
  // AUTH
  // --------------------------------------------------------------------------
  static const String _avatarBucket = 'foto-profil';
  static const int kMaxAvatarBytes = 300 * 1024; // 300 KB

  /// Mengganti ([bytes] != null) atau menghapus ([bytes] == null) foto profil.
  /// Foto disimpan di Supabase Storage dan tetap ada setelah login ulang.
  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> updateProfilePhoto(
    Uint8List? bytes, {
    String? fileName,
  }) async {
    final u = _currentUser;
    final id = u?.dbId;
    if (u == null || id == null) return 'Sesi berakhir, silakan masuk ulang.';
    if (bytes != null && bytes.length > kMaxAvatarBytes) {
      return 'Ukuran foto maksimal ${formatFileSize(kMaxAvatarBytes)}.';
    }

    final oldPath = u.fotoPath;
    String? newPath;
    String? newUrl;
    try {
      if (bytes != null) {
        final name = (fileName ?? '').toLowerCase();
        final isPng = name.endsWith('.png');
        final isWebp = name.endsWith('.webp');
        final ext = isPng ? 'png' : (isWebp ? 'webp' : 'jpg');
        final mime =
            isPng ? 'image/png' : (isWebp ? 'image/webp' : 'image/jpeg');
        newPath = '${id}_${DateTime.now().microsecondsSinceEpoch}.$ext';
        await _db.storage.from(_avatarBucket).uploadBinary(
              newPath,
              bytes,
              fileOptions: FileOptions(upsert: false, contentType: mime),
            );
        newUrl = _db.storage.from(_avatarBucket).getPublicUrl(newPath);
      }
      await _db
          .from('pengguna')
          .update({'foto_url': newUrl, 'foto_path': newPath}).eq('id', id);
    } catch (e) {
      if (newPath != null) {
        try {
          await _db.storage.from(_avatarBucket).remove([newPath]);
        } catch (_) {}
      }
      return 'Gagal menyimpan foto: ${_errText(e)}';
    }

    // Hapus file lama agar tidak memenuhi kuota Storage
    if (oldPath != null) {
      try {
        await _db.storage.from(_avatarBucket).remove([oldPath]);
      } catch (_) {}
    }

    u.fotoUrl = newUrl;
    u.fotoPath = newPath;
    u.avatarBytes = bytes;
    notifyListeners();
    return null;
  }

  /// Dipakai layar "Lupa Password". Hanya mengenali akun setelah data
  /// pengguna dimuat (setelah login).
  bool accountExists(String identifier) {
    final q = identifier.trim().toLowerCase();
    return _users.any(
      (u) => u.nim.toLowerCase() == q || u.email.toLowerCase() == q,
    );
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> changePassword(
    String oldPassword,
    String newPassword,
  ) async {
    final u = _currentUser;
    final id = u?.dbId;
    if (u == null || id == null) return 'Sesi berakhir, silakan masuk ulang.';
    if (oldPassword == newPassword) {
      return 'Password baru harus berbeda dari password lama.';
    }
    try {
      final ok = await AuthService().ubahSandi(
        penggunaId: id,
        sandiLama: oldPassword,
        sandiBaru: newPassword,
      );
      if (!ok) return 'Password lama salah.';
    } catch (e) {
      return _errText(e);
    }
    _addNotification(
      'Kata sandi diperbarui',
      'Kata sandi akun kamu berhasil diganti.',
      nim: u.nim,
    );
    notifyListeners();
    return null;
  }

  /// Lupa sandi (tanpa login): NIM + email harus cocok dengan satu akun.
  /// Memanggil fungsi database reset_sandi.
  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> resetPassword({
    required String nim,
    required String email,
    required String newPassword,
  }) async {
    try {
      final ok = await _db.rpc('reset_sandi', params: {
        'p_nim': nim.trim(),
        'p_email': email.trim(),
        'p_sandi_baru': newPassword,
      });
      if (ok != true) {
        return 'NIM dan email tidak cocok dengan akun yang terdaftar '
            '(akun admin tidak bisa direset dari sini).';
      }
      return null;
    } catch (e) {
      return _errText(e);
    }
  }

  /// Admin mereset password mahasiswa (admin memasukkan passwordnya sendiri
  /// sebagai konfirmasi; dicek di database lewat fungsi admin_reset_sandi).
  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> adminResetPassword({
    required String nim,
    required String adminPassword,
    required String newPassword,
  }) async {
    final admin = _currentUser;
    if (admin == null || !admin.isAdmin) {
      return 'Hanya admin yang bisa mereset password.';
    }
    try {
      final ok = await _db.rpc('admin_reset_sandi', params: {
        'p_admin_nim': admin.nim,
        'p_admin_sandi': adminPassword,
        'p_nim': nim,
        'p_sandi_baru': newPassword,
      });
      if (ok != true) return 'Pengguna tidak ditemukan.';
      return null;
    } catch (e) {
      return _errText(e);
    }
  }

  /// Admin memblokir ([blokir] = true) atau mengaktifkan kembali akun mahasiswa.
  /// Akun yang diblokir tidak bisa masuk. Admin harus memasukkan passwordnya
  /// sendiri sebagai konfirmasi (dicek di database).
  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> blokirPengguna({
    required String nim,
    required bool blokir,
    required String adminPassword,
    String? alasan,
  }) async {
    final admin = _currentUser;
    if (admin == null || !admin.isAdmin) {
      return 'Hanya admin yang bisa memblokir akun.';
    }
    try {
      final ok = await _db.rpc('admin_blokir_pengguna', params: {
        'p_admin_nim': admin.nim,
        'p_admin_sandi': adminPassword,
        'p_nim': nim,
        'p_blokir': blokir,
        'p_alasan': alasan,
      });
      if (ok != true) return 'Pengguna tidak ditemukan.';
    } catch (e) {
      return _errText(e);
    }
    final u = _users.where((x) => x.nim == nim).firstOrNull;
    if (u != null) {
      u.diblokir = blokir;
      u.alasanBlokir = blokir ? alasan : null;
    }
    notifyListeners();
    return null;
  }

  /// Admin menghapus akun mahasiswa beserta semua laporan, klaim, dan
  /// notifikasinya (permanen). Foto di Storage ikut dihapus.
  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> hapusPengguna({
    required String nim,
    required String adminPassword,
  }) async {
    final admin = _currentUser;
    if (admin == null || !admin.isAdmin) {
      return 'Hanya admin yang bisa menghapus akun.';
    }

    dynamic hasil;
    try {
      hasil = await _db.rpc('admin_hapus_pengguna', params: {
        'p_admin_nim': admin.nim,
        'p_admin_sandi': adminPassword,
        'p_nim': nim,
      });
    } catch (e) {
      return _errText(e);
    }
    if (hasil == null) return 'Pengguna tidak ditemukan.';

    // Bersihkan file foto milik pengguna itu di Storage (kuota hemat)
    try {
      final map = Map<String, dynamic>.from(hasil as Map);
      final fotoLaporan =
          (map['foto_laporan'] as List? ?? []).whereType<String>().toList();
      final fotoProfil = map['foto_profil'] as String?;
      if (fotoLaporan.isNotEmpty) {
        await _db.storage.from(_bucket).remove(fotoLaporan);
      }
      if (fotoProfil != null && fotoProfil.isNotEmpty) {
        await _db.storage.from(_avatarBucket).remove([fotoProfil]);
      }
    } catch (e) {
      debugPrint('Hapus foto pengguna gagal: $e');
    }

    await refresh();
    return null;
  }

  void logout() {
    _currentUser = null;
    _users.clear();
    _items.clear();
    _claims.clear();
    _notifications.clear();
    _photoPaths.clear();
    Session.clear();
    notifyListeners();
  }

  // --------------------------------------------------------------------------
  // LAPORAN BARANG
  // --------------------------------------------------------------------------
  /// Laporan yang masih aktif (belum selesai), terbaru di atas.
  List<ItemModel> get activeItems {
    final list = _items.where((i) => !i.isResolved && !i.isRejected).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<ItemModel> get recentItems => activeItems.take(5).toList();

  List<ItemModel> get myItems {
    final nim = user.nim;
    final list = _items.where((i) => i.ownerNim == nim).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int get lostCount => _items
      .where((i) => !i.isResolved && !i.isRejected && i.status == 'Hilang')
      .length;
  int get foundCount => _items
      .where((i) => !i.isResolved && !i.isRejected && i.status == 'Ditemukan')
      .length;
  int get activeCount => lostCount + foundCount;
  int get resolvedCount => _items.where((i) => i.isResolved).length;
  int get myResolvedCount => myItems.where((i) => i.isResolved).length;

  /// Laporan langsung tampil (optimistis), lalu disimpan ke Supabase di
  /// latar belakang. Jika gagal, laporan dibatalkan dan muncul pesan error.
  ItemModel addItem({
    required String title,
    required String category,
    required String status,
    required String location,
    required String description,
    Uint8List? photo,
    String? driveUrl,
    String? contactPhone,
  }) {
    // Validasi di lapisan data (jaga-jaga selain validasi di form)
    if (photo != null && photo.length > kMaxPhotoBytes) {
      throw ArgumentError('Ukuran foto melebihi ${formatFileSize(kMaxPhotoBytes)}');
    }
    final drive = normalizeDriveUrl(driveUrl);
    if (validateDriveUrl(drive) != null) {
      throw ArgumentError('Link Google Drive tidak valid');
    }
    if (photo == null && drive == null) {
      throw ArgumentError('Sertakan 1 foto atau link Google Drive');
    }

    final u = user;
    final tmp = ItemModel(
      id: _newTmpId('itm'),
      title: title,
      category: category,
      status: status,
      location: location,
      description: description,
      createdAt: DateTime.now(),
      imageBytes: photo,
      driveUrl: drive,
      contactPhone: contactPhone,
      ownerNim: u.nim,
      reporterName: u.name,
    );
    _items.insert(0, tmp);
    notifyListeners();

    unawaited(_persistItem(tmp, photo));
    return tmp;
  }

  Future<void> _persistItem(ItemModel tmp, Uint8List? photo) async {
    String? path;
    try {
      final ownerId = user.dbId;
      if (ownerId == null) throw StateError('Sesi berakhir');

      String? url;
      if (photo != null) {
        path = '${DateTime.now().microsecondsSinceEpoch}.jpg';
        await _db.storage.from(_bucket).uploadBinary(
              path,
              photo,
              fileOptions: const FileOptions(
                upsert: false,
                contentType: 'image/jpeg',
              ),
            );
        url = _db.storage.from(_bucket).getPublicUrl(path);
      }

      final row = await _db
          .from('laporan')
          .insert({
            'pengguna_id': ownerId,
            'judul': tmp.title,
            'kategori': tmp.category,
            'status': tmp.status,
            'lokasi': tmp.location,
            'deskripsi': tmp.description,
            'no_hp': tmp.contactPhone,
            'link_drive': tmp.driveUrl,
            'foto_url': url,
            'foto_path': path,
          })
          .select()
          .single();

      final real = ItemModel(
        id: '${row['id']}',
        title: tmp.title,
        category: tmp.category,
        status: tmp.status,
        location: tmp.location,
        description: tmp.description,
        createdAt: _date(row['created_at']),
        ownerNim: tmp.ownerNim,
        reporterName: tmp.reporterName,
        imageUrl: url,
        driveUrl: tmp.driveUrl,
        contactPhone: tmp.contactPhone,
      );
      final idx = _items.indexWhere((i) => i.id == tmp.id);
      if (idx >= 0) {
        _items[idx] = real;
      } else {
        _items.insert(0, real);
      }
      if (path != null) _photoPaths[real.id] = path;

      _addNotification(
        'Laporan berhasil dibuat',
        'Laporan "${tmp.title}" (${tmp.status}) sudah tampil di katalog.',
        nim: tmp.ownerNim,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Simpan laporan gagal: $e');
      _items.removeWhere((i) => i.id == tmp.id);
      notifyListeners();
      if (path != null) {
        try {
          await _db.storage.from(_bucket).remove([path]);
        } catch (_) {}
      }
      _toast('Laporan gagal disimpan: ${_errText(e)}');
    }
  }

  ItemModel? itemById(String id) => _items.where((i) => i.id == id).firstOrNull;

  /// Admin atau pemilik laporan boleh mengubah / menghapus laporan.
  bool _canManage(ItemModel item) => user.isAdmin || item.ownerNim == user.nim;

  /// Mengembalikan pesan error, atau null jika berhasil.
  String? resolveItem(String id) {
    final item = itemById(id);
    if (item == null) return 'Laporan tidak ditemukan (mungkin sudah dihapus).';
    if (_isTmp(id)) return _msgTmp;
    if (!_canManage(item)) return 'Kamu tidak punya akses ke laporan ini.';
    if (item.isResolved) return 'Laporan ini sudah ditandai selesai.';
    if (item.isRejected) {
      return 'Laporan ini ditolak, jadi tidak bisa ditandai selesai.';
    }

    item.isResolved = true;
    _addNotification(
      'Laporan selesai',
      'Laporan "${item.title}" ditandai selesai. Terima kasih!',
      nim: item.ownerNim,
    );
    // Klaim yang masih menunggu otomatis ditutup
    for (final c in _claims) {
      if (c.item.id == id && c.status == kClaimPending) {
        c.status = kClaimRejected;
        c.note = 'Laporan sudah selesai.';
        _addNotification(
          'Klaim ditutup',
          'Laporan "${item.title}" sudah selesai, sehingga klaim kamu ditutup.',
          nim: c.claimerNim,
        );
      }
    }
    notifyListeners();

    final dbId = int.parse(id);
    unawaited(_run('Menandai selesai', () async {
      await _db.from('laporan').update({
        'selesai': true,
        'tanggal_selesai': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', dbId);
      await _db
          .from('klaim')
          .update({
            'status': kClaimRejected,
            'alasan_tolak': 'Laporan sudah selesai.',
          })
          .eq('laporan_id', dbId)
          .eq('status', kClaimPending);
    }));
    return null;
  }

  /// Admin menolak laporan yang isinya tidak jelas. Laporan disembunyikan dari
  /// katalog dan pelapor menerima notifikasi berisi alasannya.
  /// Mengembalikan pesan error, atau null jika berhasil.
  String? rejectItem(String id, {required String reason}) {
    if (!user.isAdmin) return 'Hanya admin yang dapat menolak laporan.';
    final item = itemById(id);
    if (item == null) return 'Laporan tidak ditemukan (mungkin sudah dihapus).';
    if (_isTmp(id)) return _msgTmp;
    final alasan = reason.trim();
    if (alasan.isEmpty) return 'Alasan penolakan wajib diisi.';
    if (item.isResolved) {
      return 'Laporan yang sudah selesai tidak bisa ditolak.';
    }
    if (item.isRejected) return 'Laporan ini sudah ditolak.';

    item.isRejected = true;
    item.rejectReason = alasan;
    _addNotification(
      'Laporan ditolak admin',
      'Laporan "${item.title}" ditolak karena isinya kurang jelas. '
          'Alasan: $alasan. Buka laporan ini di Profil, lalu tekan '
          'Perbaiki Laporan.',
      nim: item.ownerNim,
    );
    // Klaim yang masih menunggu ikut ditutup
    for (final c in _claims) {
      if (c.item.id == id && c.status == kClaimPending) {
        c.status = kClaimRejected;
        c.note = 'Laporan ditolak admin.';
        _addNotification(
          'Klaim ditutup',
          'Laporan "${item.title}" ditolak admin, sehingga klaim kamu ditutup.',
          nim: c.claimerNim,
        );
      }
    }
    notifyListeners();

    final dbId = int.parse(id);
    unawaited(_run('Menolak laporan', () async {
      await _db
          .from('laporan')
          .update({'ditolak': true, 'alasan_penolakan': alasan}).eq('id', dbId);
      await _db
          .from('klaim')
          .update({
            'status': kClaimRejected,
            'alasan_tolak': 'Laporan ditolak admin.',
          })
          .eq('laporan_id', dbId)
          .eq('status', kClaimPending);
    }));
    return null;
  }

  /// Pelapor memperbaiki laporannya yang ditolak. Laporan tetap tersembunyi
  /// sampai admin menekan "Pulihkan".
  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> editRejectedItem(
    String id, {
    required String title,
    required String location,
    required String description,
    String? phone,
    String? driveUrl,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final item = itemById(id);
    if (item == null) return 'Laporan tidak ditemukan.';
    if (_isTmp(id)) return _msgTmp;
    if (item.ownerNim != user.nim) return 'Ini bukan laporan kamu.';
    if (!item.isRejected) return 'Laporan ini tidak sedang ditolak.';

    if (photoBytes != null && photoBytes.length > kMaxPhotoBytes) {
      return 'Ukuran foto melebihi ${formatFileSize(kMaxPhotoBytes)}.';
    }

    final oldPath = _photoPaths[id];
    try {
      final photo = photoBytes == null
          ? null
          : await LaporanService().uploadFoto(photoBytes, photoName ?? '.jpg');
      final rows = await _db
          .from('laporan')
          .update({
            if (photo != null) 'foto_url': photo['url'],
            if (photo != null) 'foto_path': photo['path'],
            'judul': title,
            'lokasi': location,
            'deskripsi': description,
            'no_hp': phone,
            'link_drive': driveUrl,
          })
          .eq('id', int.parse(id))
          .select('id');
      if (rows.isEmpty) return 'Perubahan tidak tersimpan di server.';
      // Foto lama dihapus setelah yang baru tersimpan
      if (photo != null && oldPath != null) {
        try {
          await LaporanService().hapusFoto(oldPath);
        } catch (_) {}
      }
    } catch (e) {
      return _errText(e);
    }

    for (final admin in _users.where((u) => u.isAdmin).toList()) {
      _addNotification(
        'Laporan diperbaiki',
        'Laporan "$title" sudah diperbaiki pelapor. Cek lalu pulihkan.',
        nim: admin.nim,
      );
    }
    await refresh();
    return null;
  }

  /// Admin membatalkan penolakan: laporan tampil kembali di katalog.
  /// Mengembalikan pesan error, atau null jika berhasil.
  String? restoreItem(String id) {
    if (!user.isAdmin) return 'Hanya admin yang dapat memulihkan laporan.';
    final item = itemById(id);
    if (item == null) return 'Laporan tidak ditemukan (mungkin sudah dihapus).';
    if (_isTmp(id)) return _msgTmp;
    if (!item.isRejected) return 'Laporan ini tidak sedang ditolak.';

    item.isRejected = false;
    item.rejectReason = null;
    _addNotification(
      'Laporan dipulihkan',
      'Laporan "${item.title}" sudah diterima admin dan tampil kembali '
          'di katalog.',
      nim: item.ownerNim,
    );
    notifyListeners();

    final dbId = int.parse(id);
    unawaited(_run('Memulihkan laporan', () async {
      await _db
          .from('laporan')
          .update({'ditolak': false, 'alasan_penolakan': null}).eq('id', dbId);
    }));
    return null;
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  /// [reason] = alasan penghapusan; dikirim ke pelapor jika admin yang menghapus.
  String? deleteItem(String id, {String? reason}) {
    final item = itemById(id);
    if (item == null) return 'Laporan tidak ditemukan (mungkin sudah dihapus).';
    if (_isTmp(id)) return _msgTmp;
    if (!_canManage(item)) return 'Kamu tidak punya akses ke laporan ini.';

    // Admin menghapus laporan milik orang lain -> pelapor diberi tahu
    if (user.isAdmin && item.ownerNim != user.nim) {
      final alasan = (reason ?? '').trim();
      _addNotification(
        'Laporan dihapus admin',
        'Laporan "${item.title}" dihapus oleh Satpam/Admin.'
            '${alasan.isEmpty ? '' : ' Alasan: $alasan.'}'
            ' Hubungi Pos Satpam jika ada pertanyaan.',
        nim: item.ownerNim,
      );
    }
    for (final c in _claims) {
      if (c.item.id == id && c.status == kClaimPending) {
        _addNotification(
          'Klaim dibatalkan',
          'Laporan "${item.title}" sudah dihapus, sehingga klaim kamu dibatalkan.',
          nim: c.claimerNim,
        );
      }
    }
    _items.removeWhere((i) => i.id == id);
    _claims.removeWhere((c) => c.item.id == id);
    final path = _photoPaths.remove(id);
    notifyListeners();

    final dbId = int.parse(id);
    unawaited(_run('Menghapus laporan', () async {
      await _db.from('laporan').delete().eq('id', dbId); // klaim ikut terhapus
      if (path != null) {
        await _db.storage.from(_bucket).remove([path]);
      }
    }));
    return null;
  }

  /// Laporan lawan jenis dengan kategori / kata kunci yang mirip.
  /// (Hilang -> cari Ditemukan, Ditemukan -> cari Hilang)
  List<ItemModel> similarTo(ItemModel item) {
    final opposite = item.status == 'Hilang' ? 'Ditemukan' : 'Hilang';
    final words = _words(item.title);

    final scored = <MapEntry<ItemModel, int>>[];
    for (final other in _items) {
      if (other.isResolved ||
          other.isRejected ||
          other.id == item.id ||
          other.status != opposite) {
        continue;
      }
      var score = 0;
      if (other.category == item.category) score += 1;
      score += 2 * _words(other.title).intersection(words).length;
      if (score > 0) scored.add(MapEntry(other, score));
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(3).map((e) => e.key).toList();
  }

  Set<String> _words(String text) {
    return text
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.length > 2)
        .toSet();
  }

  // --------------------------------------------------------------------------
  // KLAIM
  // --------------------------------------------------------------------------
  List<ClaimModel> get myClaims {
    final nim = user.nim;
    final list = _claims.where((c) => c.claimerNim == nim).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  bool hasClaimed(String itemId) =>
      _claims.any((c) => c.item.id == itemId && c.claimerNim == user.nim);

  /// Status klaim milik user untuk barang ini (null = belum pernah klaim).
  String? claimStatusFor(String itemId) {
    for (final c in _claims) {
      if (c.item.id == itemId && c.claimerNim == user.nim) return c.status;
    }
    return null;
  }

  void addClaim(ItemModel item, String proof) {
    if (hasClaimed(item.id)) return;
    if (_isTmp(item.id)) {
      _toast(_msgTmp);
      return;
    }
    final tmp = ClaimModel(
      id: _newTmpId('clm'),
      item: item,
      proof: proof,
      claimerNim: user.nim,
      createdAt: DateTime.now(),
    );
    _claims.add(tmp);
    notifyListeners();

    unawaited(() async {
      try {
        final myId = user.dbId;
        if (myId == null) throw StateError('Sesi berakhir');
        final row = await _db
            .from('klaim')
            .insert({
              'laporan_id': int.parse(item.id),
              'pengguna_id': myId,
              'bukti': proof,
            })
            .select()
            .single();
        final idx = _claims.indexWhere((c) => c.id == tmp.id);
        if (idx >= 0) {
          _claims[idx] = ClaimModel(
            id: '${row['id']}',
            item: item,
            proof: proof,
            claimerNim: tmp.claimerNim,
            createdAt: _date(row['created_at']),
          );
        }
        _addNotification(
          'Klaim terkirim',
          'Klaim untuk "${item.title}" menunggu verifikasi Satpam/Admin.',
          nim: user.nim,
        );
        notifyListeners();
      } catch (e) {
        debugPrint('Simpan klaim gagal: $e');
        _claims.removeWhere((c) => c.id == tmp.id);
        notifyListeners();
        _toast('Klaim gagal dikirim: ${_errText(e)}');
      }
    }());
  }

  // --------------------------------------------------------------------------
  // ADMIN (Satpam / Admin Kampus)
  // --------------------------------------------------------------------------
  /// Semua laporan (aktif + selesai), terbaru di atas.
  List<ItemModel> get allItems =>
      _items.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Semua klaim dari seluruh pengguna, terbaru di atas.
  List<ClaimModel> get allClaims =>
      _claims.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<ClaimModel> claimsWithStatus(String status) =>
      allClaims.where((c) => c.status == status).toList();

  int get pendingClaimCount =>
      _claims.where((c) => c.status == kClaimPending).length;

  int get totalUsers => _users.where((u) => !u.isAdmin).length;

  /// Semua akun mahasiswa (tanpa admin), urut nama.
  List<AppUser> get allUsers =>
      _users.where((u) => !u.isAdmin).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  int reportCountOf(String nim) =>
      _items.where((i) => i.ownerNim == nim).length;

  List<ClaimModel> claimsOf(String nim) =>
      allClaims.where((c) => c.claimerNim == nim).toList();

  String claimerName(String nim) {
    for (final u in _users) {
      if (u.nim == nim) return u.name;
    }
    return nim;
  }

  int get itemsWithDriveCount => _items.where((i) => i.hasDrive).length;
  int get itemsWithoutEvidenceCount =>
      _items.where((i) => !i.isResolved && i.lacksEvidence).length;

  ClaimModel? claimById(String id) =>
      _claims.where((c) => c.id == id).firstOrNull;

  /// Mengembalikan pesan error, atau null jika berhasil.
  String? approveClaim(String claimId) {
    if (!user.isAdmin) return 'Hanya admin yang dapat menyetujui klaim.';
    final c = claimById(claimId);
    if (c == null) return 'Klaim tidak ditemukan.';
    if (_isTmp(claimId) || _isTmp(c.item.id)) return _msgTmp;
    if (c.status != kClaimPending) return 'Klaim ini sudah diproses.';
    if (c.item.isResolved) return 'Laporan ini sudah selesai.';

    c.status = kClaimApproved;
    _addNotification(
      'Klaim disetujui',
      'Klaim kamu untuk "${c.item.title}" terverifikasi. '
          'Ambil barang di Pos Satpam dan bawa KTM.',
      nim: c.claimerNim,
    );
    // Satu barang hanya untuk satu pemilik -> klaim lain otomatis ditolak
    for (final o in _claims) {
      if (o.id != c.id &&
          o.item.id == c.item.id &&
          o.status == kClaimPending) {
        o.status = kClaimRejected;
        o.note = 'Barang sudah diverifikasi milik pengklaim lain.';
        _addNotification(
          'Klaim ditolak',
          'Barang "${o.item.title}" sudah diverifikasi milik pengklaim lain.',
          nim: o.claimerNim,
        );
      }
    }
    // Beri tahu pelapor/penemu
    if (c.item.ownerNim != c.claimerNim) {
      _addNotification(
        'Pemilik barang terverifikasi',
        'Pemilik "${c.item.title}" sudah diverifikasi Satpam. '
            'Barang akan diserahkan di Pos Satpam.',
        nim: c.item.ownerNim,
      );
    }
    notifyListeners();

    final cid = int.parse(claimId);
    final iid = int.parse(c.item.id);
    unawaited(_run('Menyetujui klaim', () async {
      await _db
          .from('klaim')
          .update({'status': kClaimApproved}).eq('id', cid);
      await _db
          .from('klaim')
          .update({
            'status': kClaimRejected,
            'alasan_tolak': 'Barang sudah diverifikasi milik pengklaim lain.',
          })
          .eq('laporan_id', iid)
          .neq('id', cid)
          .eq('status', kClaimPending);
    }));
    return null;
  }

  /// Satpam menyerahkan barang ke pemilik yang klaimnya sudah disetujui.
  /// Mengembalikan pesan error, atau null jika berhasil.
  String? handOverClaim(String claimId) {
    if (!user.isAdmin) return 'Hanya admin yang dapat menyerahkan barang.';
    final c = claimById(claimId);
    if (c == null) return 'Klaim tidak ditemukan.';
    if (_isTmp(claimId) || _isTmp(c.item.id)) return _msgTmp;
    if (c.status != kClaimApproved) {
      return 'Hanya klaim yang disetujui yang bisa diserahkan.';
    }
    if (c.item.isResolved) return 'Barang ini sudah diserahkan.';

    c.item.isResolved = true;
    _addNotification(
      'Barang sudah diserahkan',
      '"${c.item.title}" sudah diserahkan kepada kamu. Terima kasih!',
      nim: c.claimerNim,
    );
    if (c.item.ownerNim != c.claimerNim) {
      _addNotification(
        'Laporan selesai',
        'Laporan "${c.item.title}" selesai. Barang sudah diserahkan ke pemiliknya.',
        nim: c.item.ownerNim,
      );
    }
    notifyListeners();

    final iid = int.parse(c.item.id);
    unawaited(_run('Menyerahkan barang', () async {
      await _db.from('laporan').update({
        'selesai': true,
        'tanggal_selesai': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', iid);
    }));
    return null;
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  String? rejectClaim(String claimId, {String? reason}) {
    if (!user.isAdmin) return 'Hanya admin yang dapat menolak klaim.';
    final c = claimById(claimId);
    if (c == null) return 'Klaim tidak ditemukan.';
    if (_isTmp(claimId)) return _msgTmp;
    if (c.status != kClaimPending) return 'Klaim ini sudah diproses.';

    final note = reason?.trim();
    c.status = kClaimRejected;
    c.note = (note == null || note.isEmpty) ? null : note;
    _addNotification(
      'Klaim ditolak',
      'Klaim kamu untuk "${c.item.title}" belum bisa diverifikasi. '
          '${c.note != null ? 'Alasan: ${c.note}. ' : ''}'
          'Hubungi Pos Satpam untuk informasi lebih lanjut.',
      nim: c.claimerNim,
    );
    notifyListeners();

    final cid = int.parse(claimId);
    final alasan = c.note;
    unawaited(_run('Menolak klaim', () async {
      await _db
          .from('klaim')
          .update({'status': kClaimRejected, 'alasan_tolak': alasan}).eq(
              'id', cid);
    }));
    return null;
  }

  // --------------------------------------------------------------------------
  // NOTIFIKASI
  // --------------------------------------------------------------------------
  List<AppNotification> get myNotifications => _notifications
      .where((n) => n.userNim == null || n.userNim == user.nim)
      .toList();

  int get unreadCount => myNotifications.where((n) => !n.isRead).length;

  void markAllRead() {
    var changed = false;
    for (final n in myNotifications) {
      if (!n.isRead) {
        n.isRead = true;
        changed = true;
      }
    }
    if (!changed) return;
    notifyListeners();

    final myId = user.dbId;
    if (myId != null) {
      unawaited(_run('Menandai notifikasi', () async {
        await _db
            .from('notifikasi')
            .update({'sudah_dibaca': true})
            .eq('pengguna_id', myId)
            .eq('sudah_dibaca', false);
      }));
    }
  }

  /// Menambah notifikasi: tampil langsung jika untuk pengguna yang sedang
  /// login, dan selalu disimpan ke tabel notifikasi milik penerimanya.
  void _addNotification(String title, String body, {String? nim}) {
    if (nim == null || nim == user.nim) {
      _notifications.insert(
        0,
        AppNotification(
          title: title,
          body: body,
          time: DateTime.now(),
          userNim: nim,
        ),
      );
    }
    final target = nim == null ? null : _dbIdOf(nim);
    if (target == null) return;
    unawaited(
      _db.from('notifikasi').insert({
        'pengguna_id': target,
        'judul': title.length > 100 ? title.substring(0, 100) : title,
        'isi': body,
      }).then(
        (_) {},
        onError: (Object e) => debugPrint('Simpan notifikasi gagal: $e'),
      ),
    );
  }
}

// ============================================================================
// WIDGET FOTO BARANG
// ============================================================================
/// Menampilkan foto utama barang (galeri / internet). Jika tidak ada foto atau
/// gagal dimuat, tampil placeholder ikon sesuai kategori.
class ItemImage extends StatelessWidget {
  final ItemModel item;
  final double? width;
  final double height;
  final BoxFit fit;

  const ItemImage({
    super.key,
    required this.item,
    required this.height,
    this.width,
    this.fit = BoxFit.cover,
  });

  Widget _placeholder(double w, {Widget? child}) {
    return Container(
      width: w,
      height: height,
      color: const Color(0xFFEAF2FF),
      child: Center(
        child: child ??
            Icon(
              categoryIcon(item.category),
              size: (height * 0.4).clamp(20.0, 64.0).toDouble(),
              color: const Color(0xFF93B4F0),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = width ?? double.infinity;
    // Decode gambar sesuai ukuran tampil -> hemat memori perangkat
    final cache = (height * MediaQuery.devicePixelRatioOf(context))
        .clamp(64.0, 1600.0)
        .round();

    final bytes = item.imageBytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: w,
        height: height,
        fit: fit,
        cacheHeight: cache,
        gaplessPlayback: true,
        errorBuilder: (context, error, stack) => _placeholder(w),
      );
    }

    final url = item.imageUrl;
    if (url == null || url.isEmpty) return _placeholder(w);

    return Image.network(
      url,
      width: w,
      height: height,
      fit: fit,
      cacheHeight: cache,
      errorBuilder: (context, error, stack) => _placeholder(w),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _placeholder(
          w,
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
  }
}

// ============================================================================
// LAYAR PENCARIAN
// ============================================================================
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final AppStore _store = AppStore.instance;
  final TextEditingController _searchController = TextEditingController();

  String _selectedStatus = 'Semua';
  String? _selectedCategory;
  String _searchQuery = '';
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    AppNav.searchRequest.addListener(_onSearchRequest);
  }

  @override
  void dispose() {
    AppNav.searchRequest.removeListener(_onSearchRequest);
    _searchController.dispose();
    super.dispose();
  }

  // Dipanggil saat Beranda membuka Pencarian (misal ketuk kategori)
  void _onSearchRequest() {
    setState(() {
      _selectedCategory = AppNav.pendingCategory;
      _selectedStatus = 'Semua';
      _searchController.clear();
      _searchQuery = '';
    });
  }

  // Sudah disaring kategori & kata kunci, belum disaring status
  // (dipakai juga untuk angka di tab).
  List<ItemModel> get _matchingItems {
    final query = _searchQuery.toLowerCase().trim();

    final list = _store.activeItems.where((item) {
      final matchesCategory =
          _selectedCategory == null || item.category == _selectedCategory;
      final matchesSearch = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.location.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();

    // activeItems sudah terbaru -> terlama
    return _newestFirst ? list : list.reversed.toList();
  }

  List<ItemModel> get _filteredItems => _matchingItems
      .where((i) => _selectedStatus == 'Semua' || i.status == _selectedStatus)
      .toList();

  int _countStatus(String status) =>
      _matchingItems.where((i) => i.status == status).length;

  void _showFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Filter Kategori',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setState(() => _selectedCategory = null);
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kCategories.map((c) {
                    final selected = _selectedCategory == c.name;
                    return ChoiceChip(
                      label: Text(c.name),
                      avatar: Icon(
                        c.icon,
                        size: 16,
                        color:
                            selected ? Colors.white : const Color(0xFF1E2378),
                      ),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: const Color(0xFF1E2378),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color:
                            selected ? Colors.white : const Color(0xFF0F172A),
                      ),
                      onSelected: (_) {
                        setState(
                          () => _selectedCategory = selected ? null : c.name,
                        );
                        Navigator.pop(sheetContext);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FD),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) => _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final filteredList = _filteredItems;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E2378), Color(0xFF434DBA)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E2378).withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'BSI',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Eksplorasi Katalog',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'BSI Cengkareng',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 22),

          const Text(
            'Temukan Barang Kamu 🔍',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Katalog barang hilang dan ditemukan di seluruh area kampus BSI.',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),

          const SizedBox(height: 20),

          // PENCARIAN
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.035),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: 'Cari nama barang, merk, atau lokasi...',
                      hintStyle: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF94A3B8),
                      ),
                      border: InputBorder.none,
                      icon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF1E2378),
                        size: 22,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.clear_rounded,
                                color: Color(0xFF94A3B8),
                                size: 18,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _showFilterSheet,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E2378), Color(0xFF3B41C5)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E2378).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      if (_selectedCategory != null)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // STATUS (jumlah dihitung otomatis dari data)
          Row(
            children: [
              _buildStatusPill('Semua (${_matchingItems.length})', 'Semua'),
              const SizedBox(width: 10),
              _buildStatusPill('Hilang (${_countStatus('Hilang')})', 'Hilang'),
              const SizedBox(width: 10),
              _buildStatusPill(
                'Ditemukan (${_countStatus('Ditemukan')})',
                'Ditemukan',
              ),
            ],
          ),

          if (_selectedCategory != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: InputChip(
                label: Text(
                  'Kategori: $_selectedCategory',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E2378),
                  ),
                ),
                backgroundColor: const Color(0xFFEEF0FF),
                side: BorderSide.none,
                onDeleted: () => setState(() => _selectedCategory = null),
              ),
            ),

          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Menampilkan ${filteredList.length} Laporan',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              PopupMenuButton<bool>(
                onSelected: (v) => setState(() => _newestFirst = v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: true, child: Text('Terbaru')),
                  PopupMenuItem(value: false, child: Text('Terlama')),
                ],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Urutkan: ',
                      style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                    Text(
                      '${_newestFirst ? 'Terbaru' : 'Terlama'} ▾',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E2378),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          filteredList.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 48,
                        color: Color(0xFF94A3B8),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Barang tidak ditemukan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Coba kata kunci atau status pencarian lain.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredList.length,
                  // Tinggi kartu tetap supaya isi tidak overflow di layar kecil
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisExtent: 236,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 16,
                  ),
                  itemBuilder: (context, index) {
                    return _buildItemCard(filteredList[index]);
                  },
                ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStatusPill(String label, String value) {
    final isSelected = _selectedStatus == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedStatus = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFF1E2378), Color(0xFF3B41C5)],
                  )
                : null,
            color: isSelected ? null : Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF1E2378).withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : const Color(0xFF475569),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openDetail(ItemModel item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailReportScreen(item: item)),
    );
  }

  Widget _buildItemCard(ItemModel item) {
    final isHilang = item.status == 'Hilang';

    return GestureDetector(
      onTap: () => _openDetail(item),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: ItemImage(item: item, height: 120),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isHilang
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: (isHilang ? Colors.red : Colors.green)
                              .withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      item.status,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                if (item.hasDrive)
                  Positioned(
                    bottom: 6,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.add_to_drive_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 6,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.date,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.category.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF5B67F1),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 12,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          item.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // TOMBOL LIHAT DETAIL
                  Container(
                    width: double.infinity,
                    height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Lihat Detail',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E2378),
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 12,
                            color: Color(0xFF1E2378),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}