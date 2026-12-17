import 'package:flutter/material.dart';

import 'search_screen.dart';

/// Form "Saya Menemukan Barang Ini" untuk laporan berstatus Hilang.
/// Penemu memberi tahu pelapor (pemilik) di mana barang ditemukan.
class FoundItemScreen extends StatefulWidget {
  final ItemModel item;
  const FoundItemScreen({super.key, required this.item});

  @override
  State<FoundItemScreen> createState() => _FoundItemScreenState();
}

class _FoundItemScreenState extends State<FoundItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _locController = TextEditingController();
  final _noteController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _locController.dispose();
    _noteController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    (AppStore.instance as dynamic).reportFound(
      widget.item,
      foundLocation: _locController.text.trim(),
      note: _noteController.text.trim(),
      phone: _phoneController.text.trim(),
    );

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Terima kasih! Pemilik sudah diberi tahu.'),
        backgroundColor: Color(0xFF10B981),
      ),
    );
  }

  InputDecoration _deco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12.5),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          t,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F1F3D),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: const Text(
          'Saya Menemukan Barang Ini',
          style: TextStyle(
            color: Color(0xFF0F1F3D),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F1F3D)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDBE7FB)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ItemImage(item: item, width: 56, height: 56),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Barang yang dicari',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F1F3D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Beri tahu pemilik di mana dan dalam kondisi apa barang ini '
                'ditemukan. Pemilik akan menerima notifikasi berisi kabar '
                'darimu. Kamu juga bisa menitipkan barang ke Pos Satpam.',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              _label('Di mana barang ditemukan?'),
              TextFormField(
                controller: _locController,
                decoration: _deco('Contoh: Kantin lantai 1, dekat tangga'),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Harap isi lokasi penemuan'
                    : null,
              ),
              const SizedBox(height: 16),
              _label('Catatan untuk pemilik'),
              TextFormField(
                controller: _noteController,
                maxLines: 4,
                decoration: _deco(
                  'Contoh: Barang sudah saya titipkan ke Pos Satpam, kondisi '
                  'masih baik.',
                ),
                validator: (v) => (v == null || v.trim().length < 10)
                    ? 'Tulis catatan singkat (minimal 10 karakter)'
                    : null,
              ),
              const SizedBox(height: 16),
              _label('Nomor WhatsApp kamu (opsional)'),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: _deco('08xxxxxxxxxx'),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  return normalizePhone(t).length < 10
                      ? 'Nomor tidak valid'
                      : null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Kirim Kabar ke Pemilik',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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
}