import 'package:flutter/material.dart';

import 'search_screen.dart';

/// Foto utama barang (SATU foto). Ketuk -> layar penuh dengan zoom.
///
/// [overlays] = widget tambahan di atas foto (misal badge status),
/// harus berupa Positioned.
class ItemPhoto extends StatelessWidget {
  final ItemModel item;
  final double height;
  final List<Widget> overlays;

  const ItemPhoto({
    super.key,
    required this.item,
    this.height = 250,
    this.overlays = const [],
  });

  void _openViewer(BuildContext context) {
    if (!item.hasPhoto) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PhotoViewerScreen(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: () => _openViewer(context),
            child: ItemImage(item: item, height: height),
          ),
          if (item.hasPhoto)
            Positioned(
              right: 12,
              bottom: 12,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.zoom_out_map_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ...overlays,
        ],
      ),
    );
  }
}

/// Layar penuh (zoom) untuk foto utama.
class PhotoViewerScreen extends StatelessWidget {
  final ItemModel item;
  const PhotoViewerScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: InteractiveViewer(
        minScale: 1,
        maxScale: 4,
        child: Center(
          child: ItemImage(item: item, height: screenH, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// Kartu / tombol untuk membuka link Google Drive berisi foto lengkap.
/// Tidak menampilkan apa pun jika laporan tidak punya link Drive
/// (kecuali [showWhenEmpty] = true -> tampil status "tidak ada link").
class DriveLinkCard extends StatelessWidget {
  final String? url;
  final String title;
  final bool showWhenEmpty;

  const DriveLinkCard({
    super.key,
    required this.url,
    this.title = 'Dokumentasi Lengkap',
    this.showWhenEmpty = false,
  });

  static const _blue = Color(0xFF1D4ED8);

  @override
  Widget build(BuildContext context) {
    final link = url;
    final has = link != null && link.isNotEmpty;
    if (!has && !showWhenEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: has ? const Color(0xFFEFF6FF) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: has ? const Color(0xFFBFD3F8) : const Color(0xFFDBE7FB),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.add_to_drive_rounded,
              size: 22,
              color: has ? _blue : const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F1F3D),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  has
                      ? 'Foto detail tersimpan di Google Drive pelapor'
                      : 'Pelapor tidak menyertakan link Google Drive',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          if (has) ...[
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => openExternalUrl(context, link),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text(
                'Buka Drive',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}