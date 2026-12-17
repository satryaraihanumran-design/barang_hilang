import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'search_screen.dart';

/// Form pelapor untuk memperbaiki laporan yang ditolak admin.
class EditRejectedScreen extends StatefulWidget {
  final ItemModel item;
  const EditRejectedScreen({super.key, required this.item});

  @override
  State<EditRejectedScreen> createState() => _EditRejectedScreenState();
}

class _EditRejectedScreenState extends State<EditRejectedScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.item.title);
  late final _location = TextEditingController(text: widget.item.location);
  late final _desc = TextEditingController(text: widget.item.description);
  late final _phone = TextEditingController(text: widget.item.contactPhone);
  late final _drive = TextEditingController(text: widget.item.driveUrl);
  bool _saving = false;
  Uint8List? _photo;
  String? _photoName;

  Future<void> _pick(ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: kPhotoQuality,
        maxWidth: kPhotoMaxDimension.toDouble(),
        maxHeight: kPhotoMaxDimension.toDouble(),
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final name = file.name.toLowerCase();
      // Server hanya menerima JPEG/WebP
      if (name.endsWith('.png') || bytes.length > kMaxPhotoBytes) {
        messenger.showSnackBar(SnackBar(
          content: Text(
            'Pakai foto JPG/WebP maksimal ${formatFileSize(kMaxPhotoBytes)}.',
          ),
        ));
        return;
      }
      setState(() {
        _photo = bytes;
        _photoName = name;
      });
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  Widget _photoSection() {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: double.infinity,
            height: 200,
            child: _photo != null
                ? Image.memory(_photo!, fit: BoxFit.cover)
                : ItemImage(item: widget.item, height: 200),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_rounded),
              label: const Text('Ganti dari Galeri'),
            ),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _pick(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_rounded),
              label: const Text('Kamera'),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  void dispose() {
    for (final c in [_title, _location, _desc, _phone, _drive]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    String? orNull(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    final error = await AppStore.instance.editRejectedItem(
      widget.item.id,
      title: _title.text.trim(),
      location: _location.text.trim(),
      description: _desc.text.trim(),
      phone: orNull(_phone),
      driveUrl: orNull(_drive),
      photoBytes: _photo,
      photoName: _photoName,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    messenger.showSnackBar(SnackBar(
      content: Text(error ?? 'Perbaikan terkirim. Menunggu admin.'),
    ));
    if (error == null) navigator.popUntil((r) => r.isFirst);
  }

  Widget _field(
    String label,
    TextEditingController c, {
    bool required = true,
    int lines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        maxLines: lines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) => required && (v ?? '').trim().isEmpty
            ? '$label wajib diisi'
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perbaiki Laporan')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text('Alasan ditolak: ${widget.item.rejectReason ?? '-'}'),
              const SizedBox(height: 16),
              _photoSection(),
              _field('Nama barang', _title),
              _field('Lokasi', _location),
              _field('Deskripsi', _desc, lines: 4),
              _field('Nomor WhatsApp', _phone, required: false),
              _field('Link Google Drive', _drive, required: false),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan...' : 'Kirim Perbaikan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}