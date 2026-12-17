import 'package:flutter/material.dart';

import '../detail_serc/search_screen.dart';
import '../tampilan_beranda/add_report_screen.dart';
import 'admin_theme.dart';

// ============================================================================
// KELOLA LAPORAN
// Layar lebar  -> tabel data (DataTable)
// Layar sempit -> kartu
// ============================================================================
class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

enum _Sort { newest, oldest, title }

class _AdminReportsPageState extends State<AdminReportsPage> {
  final AppStore _store = AppStore.instance;
  final TextEditingController _search = TextEditingController();
  String _filter = 'Semua';
  _Sort _sort = _Sort.newest;

  static const _filters = ['Semua', 'Hilang', 'Ditemukan', 'Selesai', 'Ditolak'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matchesFilter(ItemModel i, String f) => switch (f) {
        'Hilang' => !i.isResolved && !i.isRejected && i.status == 'Hilang',
        'Ditemukan' =>
          !i.isResolved && !i.isRejected && i.status == 'Ditemukan',
        'Selesai' => i.isResolved,
        'Ditolak' => i.isRejected,
        _ => true,
      };

  /// Satu kali lintas data: hitung jumlah tiap filter + hasil yang tampil.
  ({Map<String, int> counts, List<ItemModel> list}) _compute() {
    final q = _search.text.trim().toLowerCase();
    final all = _store.allItems; // sudah terurut terbaru
    final counts = {for (final f in _filters) f: 0};
    final result = <ItemModel>[];

    for (final i in all) {
      final matchesQuery = q.isEmpty ||
          i.title.toLowerCase().contains(q) ||
          i.location.toLowerCase().contains(q) ||
          i.reporterName.toLowerCase().contains(q) ||
          i.category.toLowerCase().contains(q);
      if (!matchesQuery) continue;
      for (final f in _filters) {
        if (_matchesFilter(i, f)) counts[f] = counts[f]! + 1;
      }
      if (_matchesFilter(i, _filter)) result.add(i);
    }

    switch (_sort) {
      case _Sort.newest:
        break;
      case _Sort.oldest:
        result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case _Sort.title:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }
    return (counts: counts, list: result);
  }

  Future<void> _resolve(ItemModel item) async {
    final ok = await confirmDialog(
      context,
      title: 'Tandai Selesai?',
      message: 'Laporan "${item.title}" akan ditandai selesai '
          '(barang sudah kembali ke pemiliknya). Klaim yang masih menunggu '
          'otomatis ditutup.',
      confirmText: 'Selesai',
    );
    if (!ok || !mounted) return;
    adminRun(
      context,
      () => _store.resolveItem(item.id),
      success: 'Laporan ditandai selesai.',
      successColor: AdminColors.green,
    );
  }

  Future<void> _tolak(ItemModel item) async {
    final reason = await adminReasonDialog(
      context,
      title: 'Tolak Laporan?',
      message: 'Gunakan jika isi laporan tidak jelas. Laporan '
          '"${item.title}" disembunyikan dari katalog dan pelapor menerima '
          'alasannya lewat notifikasi.',
      confirmText: 'Tolak',
      hint: 'Alasan penolakan (wajib)',
      required: true,
    );
    if (reason == null || !mounted) return;
    adminRun(
      context,
      () => _store.rejectItem(item.id, reason: reason),
      success: 'Laporan ditolak. Pelapor sudah diberi tahu.',
    );
  }

  Future<void> _delete(ItemModel item) async {
    final reason = await adminReasonDialog(
      context,
      title: 'Hapus Laporan?',
      message: 'Laporan "${item.title}" beserta klaimnya akan dihapus '
          'permanen. Tulis alasannya, pelapor akan menerimanya lewat '
          'notifikasi.',
      confirmText: 'Hapus',
      hint: 'Alasan penghapusan (wajib)',
      required: true,
    );
    if (reason == null || !mounted) return;
    adminRun(
      context,
      () => _store.deleteItem(item.id, reason: reason),
      success: 'Laporan dihapus.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = adminIsWide(context);

    return Scaffold(
      backgroundColor: AdminColors.bg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddReportScreen()),
        ),
        backgroundColor: AdminColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Input Laporan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final data = _compute();
            final list = data.list;
            return AdminBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminPageHeader(
                    'Kelola Laporan',
                    '${_store.allItems.length} laporan di seluruh kampus',
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: AdminSearchField(
                          controller: _search,
                          hint: 'Cari judul, lokasi, kategori, atau pelapor...',
                          onChanged: () => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _sortMenu(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AdminFilterBar(
                    options: data.counts,
                    selected: _filter,
                    onSelected: (f) => setState(() => _filter = f),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: list.isEmpty
                        ? adminEmpty(
                            Icons.inbox_rounded,
                            'Tidak ada laporan',
                            hint: _search.text.isNotEmpty
                                ? 'Coba kata kunci lain atau ubah filter'
                                : null,
                          )
                        : wide
                            ? _table(list)
                            : ListView.separated(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.only(bottom: 90),
                                itemCount: list.length,
                                separatorBuilder: (context, i) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, i) =>
                                    _reportCard(list[i]),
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

  Widget _sortMenu() {
    return PopupMenuButton<_Sort>(
      tooltip: 'Urutkan',
      initialValue: _sort,
      onSelected: (v) => setState(() => _sort = v),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => const [
        PopupMenuItem(value: _Sort.newest, child: Text('Terbaru')),
        PopupMenuItem(value: _Sort.oldest, child: Text('Terlama')),
        PopupMenuItem(value: _Sort.title, child: Text('Judul A–Z')),
      ],
      child: Container(
        height: 48,
        width: 48,
        decoration: adminCardDeco().copyWith(
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.sort_rounded, color: AdminColors.navy),
      ),
    );
  }

  // ---- TABEL (layar lebar) -------------------------------------------------
  Widget _table(List<ItemModel> list) {
    const head = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.bold,
      color: AdminColors.muted,
    );
    const cell = TextStyle(fontSize: 12.5, color: AdminColors.text);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 90),
      decoration: adminCardDeco(),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 860),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowColor: WidgetStateProperty.all(AdminColors.bg),
              dataRowMinHeight: 64,
              dataRowMaxHeight: 64,
              columnSpacing: 24,
              dividerThickness: 0.6,
              columns: const [
                DataColumn(label: Text('Foto', style: head)),
                DataColumn(label: Text('Barang', style: head)),
                DataColumn(label: Text('Status', style: head)),
                DataColumn(label: Text('Lokasi', style: head)),
                DataColumn(label: Text('Pelapor', style: head)),
                DataColumn(label: Text('Tanggal', style: head)),
                DataColumn(label: Text('Drive', style: head)),
                DataColumn(label: Text('Aksi', style: head)),
              ],
              rows: [
                for (final i in list)
                  DataRow(
                    onSelectChanged: (_) => showAdminItemSheet(context, i.id),
                    cells: [
                      DataCell(AdminThumb(i, size: 44)),
                      DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 200),
                          child: Text(
                            i.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: cell.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      DataCell(adminItemBadge(i)),
                      DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Text(
                            i.location,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: cell,
                          ),
                        ),
                      ),
                      DataCell(Text(i.reporterName, style: cell)),
                      DataCell(Text(i.date, style: cell)),
                      DataCell(
                        i.hasDrive
                            ? IconButton(
                                tooltip: 'Buka Google Drive',
                                icon: const Icon(
                                  Icons.add_to_drive_rounded,
                                  color: AdminColors.primary,
                                ),
                                onPressed: () =>
                                    openExternalUrl(context, i.driveUrl!),
                              )
                            : const Text('–',
                                style: TextStyle(color: AdminColors.subtle)),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip:
                                  i.isRejected ? 'Sudah ditolak' : 'Tolak laporan',
                              icon: const Icon(Icons.block_rounded),
                              color: AdminColors.gold,
                              onPressed: (i.isResolved || i.isRejected)
                                  ? null
                                  : () => _tolak(i),
                            ),
                            IconButton(
                              tooltip: i.isResolved
                                  ? 'Sudah selesai'
                                  : 'Tandai selesai',
                              icon: const Icon(
                                  Icons.check_circle_outline_rounded),
                              color: AdminColors.green,
                              onPressed: (i.isResolved || i.isRejected)
                                  ? null
                                  : () => _resolve(i),
                            ),
                            IconButton(
                              tooltip: 'Hapus',
                              icon: const Icon(Icons.delete_outline_rounded),
                              color: AdminColors.red,
                              onPressed: () => _delete(i),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---- KARTU (layar sempit) ------------------------------------------------
  Widget _reportCard(ItemModel item) {
    return AdminCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Column(
        children: [
          AdminItemTile(item),
          const Divider(height: 18, color: AdminColors.border),
          Row(
            children: [
              if (item.hasDrive)
                TextButton.icon(
                  onPressed: () => openExternalUrl(context, item.driveUrl!),
                  icon: const Icon(Icons.add_to_drive_rounded, size: 18),
                  label: const Text(
                    'Drive',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AdminColors.primary,
                  ),
                ),
              const Spacer(),
              if (!item.isResolved && !item.isRejected)
                TextButton.icon(
                  onPressed: () => _tolak(item),
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: const Text(
                    'Tolak',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: TextButton.styleFrom(foregroundColor: AdminColors.gold),
                ),
              if (!item.isResolved && !item.isRejected)
                TextButton.icon(
                  onPressed: () => _resolve(item),
                  icon: const Icon(Icons.check_circle_outline_rounded,
                      size: 18),
                  label: const Text(
                    'Selesai',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style:
                      TextButton.styleFrom(foregroundColor: AdminColors.green),
                ),
              TextButton.icon(
                onPressed: () => _delete(item),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text(
                  'Hapus',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(foregroundColor: AdminColors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }
}