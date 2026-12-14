import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart';
import 'package:image_picker/image_picker.dart';

class AddReportScreen extends StatefulWidget {
  const AddReportScreen({super.key});

  @override
  State<AddReportScreen> createState() => _AddReportScreenState();
}

class _AddReportScreenState extends State<AddReportScreen> {
  final _formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final locationController = TextEditingController();
  final phoneController = TextEditingController();
  final driveController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  String reportType = 'Hilang';
  String? selectedCategory;

  /// Maksimal SATU foto utama (sudah dikompres saat dipilih).
  Uint8List? _photo;
  bool _isPickingImage = false;
  bool _isSubmitting = false;
  bool _evidenceError = false;

  // Daftar kategori sama dengan Beranda & Pencarian
  final List<String> categories = kCategories.map((c) => c.name).toList();

  void _showSourceSheet() {
    if (_isPickingImage) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Foto Utama',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Maksimal 1 foto, otomatis dikecilkan (maks. '
                '${formatFileSize(kMaxPhotoBytes)}).',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEEF2FF),
                  child: Icon(
                    Icons.photo_library_rounded,
                    color: Color(0xFF1E2378),
                  ),
                ),
                title: const Text(
                  'Pilih dari Galeri',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEEF2FF),
                  child: Icon(
                    Icons.photo_camera_rounded,
                    color: Color(0xFF1E2378),
                  ),
                ),
                title: const Text(
                  'Ambil dari Kamera',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);

    try {
      // Kompresi dilakukan saat memilih: hasilnya kecil (biasanya 100-400 KB)
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: kPhotoQuality,
        maxWidth: kPhotoMaxDimension.toDouble(),
        maxHeight: kPhotoMaxDimension.toDouble(),
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        _showMessage('File foto kosong atau rusak.');
        return;
      }
      if (bytes.length > kMaxPhotoBytes) {
        _showMessage(
          'Foto terlalu besar (${formatFileSize(bytes.length)}). '
          'Maksimal ${formatFileSize(kMaxPhotoBytes)}. Pilih foto lain.',
        );
        return;
      }

      setState(() {
        _photo = bytes;
        _evidenceError = false;
      });
    } catch (e) {
      debugPrint('Gagal ambil gambar ($source): $e');
      if (!mounted) return;
      final msg = e.toString().toLowerCase();
      if (source == ImageSource.camera &&
          (msg.contains('camera_access_denied') ||
              msg.contains('permission'))) {
        _showMessage(
          'Izin kamera ditolak. Aktifkan di Pengaturan > Aplikasi > Izin.',
        );
      } else if (source == ImageSource.camera &&
          (msg.contains('no_available_camera') ||
              msg.contains('cameradelegate') ||
              msg.contains('unimplemented'))) {
        _showMessage(
          'Kamera tidak tersedia di perangkat ini. Coba di HP/emulator '
          'yang punya kamera, atau pilih dari Galeri.',
        );
      } else {
        _showMessage('Gagal memilih gambar. Silakan coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  void _removePhoto() => setState(() => _photo = null);

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();

    final formOk = _formKey.currentState!.validate();

    // Foto utama WAJIB (1 foto). Link Drive hanya opsional.
    if (_photo == null) {
      setState(() => _evidenceError = true);
      _showMessage('Tambahkan 1 foto barang terlebih dahulu.');
      return;
    }
    if (!formOk) return;

    setState(() => _isSubmitting = true);

    try {
      AppStore.instance.addItem(
        title: titleController.text.trim(),
        category: selectedCategory!,
        status: reportType,
        location: locationController.text.trim(),
        description: descriptionController.text.trim(),
        photo: _photo,
        driveUrl: driveController.text,
        contactPhone: phoneController.text.trim().isEmpty
            ? null
            : normalizePhone(phoneController.text),
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: Color(0xFFECFDF5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF10B981),
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Laporan Terkirim!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Laporan kamu sudah masuk ke katalog dan '
                    'bisa dilihat oleh civitas kampus.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        if (mounted) Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E2378),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Selesai',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } on ArgumentError catch (e) {
      _showMessage(e.message?.toString() ?? 'Data laporan tidak valid.');
    } catch (e) {
      debugPrint('Gagal mengirim laporan: $e');
      _showMessage('Gagal mengirim laporan. Silakan coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    locationController.dispose();
    phoneController.dispose();
    driveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: const Text(
          'Buat Laporan Barang',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel('Tipe Laporan'),
                Row(
                  children: [
                    Expanded(
                      child: _buildTypeButton(
                        'Barang Hilang',
                        'Hilang',
                        const Color(0xFFEF4444),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTypeButton(
                        'Barang Ditemukan',
                        'Ditemukan',
                        const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _buildLabel('Foto Barang (wajib: 1 foto)'),
                _buildImagePicker(),
                const SizedBox(height: 14),
                _buildDriveField(),
                if (_evidenceError)
                  const Padding(
                    padding: EdgeInsets.only(top: 8, left: 4),
                    child: Text(
                      'Foto utama wajib diisi.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFFEF4444)),
                    ),
                  ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel('Nama / Judul Barang'),
                      TextFormField(
                        controller: titleController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _buildInputDecoration(
                          'Contoh: Tas Ransel Hitam',
                          Icons.card_giftcard_rounded,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama barang wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      _buildLabel('Kategori Barang'),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        isExpanded: true,
                        decoration: _buildInputDecoration(
                          'Pilih Kategori',
                          Icons.category_rounded,
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(
                              category,
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedCategory = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Pilih kategori barang';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      _buildLabel('Lokasi Terakhir / Ditemukan'),
                      TextFormField(
                        controller: locationController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _buildInputDecoration(
                          'Contoh: Lobi Utama Kampus',
                          Icons.location_on_rounded,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Lokasi wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      _buildLabel('Deskripsi & Ciri-Ciri Khusus'),
                      TextFormField(
                        controller: descriptionController,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 4,
                        decoration: _buildInputDecoration(
                          'Jelaskan warna, merek, atau ciri khusus barang...',
                          Icons.notes_rounded,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Deskripsi wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      _buildLabel('No. WhatsApp (opsional)'),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: _buildInputDecoration(
                          'Contoh: 08123456789',
                          Icons.chat_rounded,
                        ),
                        validator: (value) {
                          final v = value?.trim() ?? '';
                          if (v.isEmpty) return null;
                          final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
                          if (digits.length < 9 || digits.length > 15) {
                            return 'Nomor WhatsApp tidak valid';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitReport,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E2378),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.send_rounded, size: 18),
                              SizedBox(width: 10),
                              Text(
                                'Kirim Laporan Sekarang',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    final photo = _photo;

    if (_isPickingImage && photo == null) {
      return Container(
        width: double.infinity,
        height: 160,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Color(0xFF1E2378)),
        ),
      );
    }

    // Belum ada foto -> kotak unggah
    if (photo == null) {
      return GestureDetector(
        onTap: _showSourceSheet,
        child: Container(
          width: double.infinity,
          height: 160,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _evidenceError
                  ? const Color(0xFFEF4444)
                  : const Color(0xFFCBD5E1),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF2FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_photo_alternate_rounded,
                  color: Color(0xFF1E2378),
                  size: 30,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Unggah 1 Foto Utama',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E2378),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Maks. 1 foto, ${formatFileSize(kMaxPhotoBytes)} (otomatis dikecilkan)',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
      );
    }

    // Sudah ada foto -> pratinjau + info ukuran
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              photo,
              width: 88,
              height: 88,
              fit: BoxFit.cover,
              cacheWidth: 264,
              errorBuilder: (context, error, stackTrace) => const SizedBox(
                width: 88,
                height: 88,
                child: Center(child: Icon(Icons.broken_image_rounded)),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: Color(0xFF10B981),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Foto utama siap',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  formatFileSize(photo.length),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _isPickingImage ? null : _showSourceSheet,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                      label: const Text('Ganti'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: const Color(0xFF1E2378),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _removePhoto,
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text('Hapus'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: const Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriveField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.add_to_drive_rounded,
                  size: 18, color: Color(0xFF1D4ED8)),
              SizedBox(width: 8),
              Text(
                'Link Google Drive (opsional)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF334155),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: driveController,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: _buildInputDecoration(
              'https://drive.google.com/drive/folders/...',
              Icons.link_rounded,
            ),
            validator: (v) => validateDriveUrl(v),
          ),
          const SizedBox(height: 8),
          const Text(
            'Simpan foto-foto detail barang di Google Drive, lalu atur akses '
            '"Siapa saja yang memiliki link" (Viewer) agar Satpam/Admin bisa '
            'membukanya.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.4,
              color: Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeButton(String label, String value, Color activeColor) {
    final bool isSelected = reportType == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          reportType = value;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? activeColor : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: activeColor.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF334155),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
      prefixIcon: Icon(icon, color: const Color(0xFF1E2378), size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF1E2378), width: 1.5),
      ),
    );
  }
}