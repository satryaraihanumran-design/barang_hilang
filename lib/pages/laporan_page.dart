import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/laporan.dart';
import '../services/laporan_service.dart';

class LaporanPage extends StatefulWidget {
  final int penggunaId;
  final bool isAdmin;

  const LaporanPage({
    super.key,
    required this.penggunaId,
    this.isAdmin = false,
  });

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  final LaporanService service = LaporanService();
  late Future<List<Laporan>> dataLaporan;

  static const kategoriList = [
    'Elektronik',
    'Dokumen',
    'Kunci',
    'Aksesoris',
    'Pakaian',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    dataLaporan = service.getLaporan();
  }

  void refreshData() {
    setState(() {
      dataLaporan = service.getLaporan();
    });
  }

  void pesan(String teks, {Color? warna}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: warna),
    );
  }

  // 08xxxx -> 628xxxx (sesuai constraint di database)
  String? normalisasiHp(String input) {
    var hp = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (hp.isEmpty) return null;
    if (hp.startsWith('0')) hp = '62${hp.substring(1)}';
    return hp;
  }

  // FORM TAMBAH DAN EDIT
  Future<void> bukaForm({Laporan? laporan}) async {
    final judulC = TextEditingController(text: laporan?.judul ?? '');
    final lokasiC = TextEditingController(text: laporan?.lokasi ?? '');
    final deskripsiC = TextEditingController(text: laporan?.deskripsi ?? '');
    final hpC = TextEditingController(text: laporan?.noHp ?? '');
    final driveC = TextEditingController(text: laporan?.linkDrive ?? '');

    String kategori = laporan?.kategori ?? kategoriList.first;
    String status = laporan?.status ?? 'Hilang';
    Uint8List? fotoBytes;
    String? fileName;
    bool loading = false;
    final picker = ImagePicker();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                laporan == null ? 'Tambah Laporan' : 'Edit Laporan',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // FOTO
                      CircleAvatar(
                        radius: 55,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: fotoBytes != null
                            ? MemoryImage(fotoBytes!)
                            : (laporan?.fotoUrl != null
                                ? NetworkImage(laporan!.fotoUrl!)
                                : null) as ImageProvider?,
                        child: fotoBytes == null && laporan?.fotoUrl == null
                            ? const Icon(Icons.image, size: 45)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: loading
                            ? null
                            : () async {
                                final image = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 70,
                                  maxWidth: 1024,
                                );
                                if (image != null) {
                                  fotoBytes = await image.readAsBytes();
                                  fileName = image.name;
                                  setDialogState(() {});
                                }
                              },
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Pilih Foto'),
                      ),
                      const SizedBox(height: 16),
                      // STATUS
                      DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'Hilang', child: Text('Hilang')),
                          DropdownMenuItem(
                              value: 'Ditemukan', child: Text('Ditemukan')),
                        ],
                        onChanged: loading
                            ? null
                            : (v) => setDialogState(() => status = v!),
                      ),
                      const SizedBox(height: 12),
                      // KATEGORI
                      DropdownButtonFormField<String>(
                        initialValue: kategori,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          border: OutlineInputBorder(),
                        ),
                        items: kategoriList
                            .map((k) =>
                                DropdownMenuItem(value: k, child: Text(k)))
                            .toList(),
                        onChanged: loading
                            ? null
                            : (v) => setDialogState(() => kategori = v!),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: judulC,
                        maxLength: 100,
                        decoration: const InputDecoration(
                          labelText: 'Judul',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: lokasiC,
                        decoration: const InputDecoration(
                          labelText: 'Lokasi',
                          prefixIcon: Icon(Icons.place),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: deskripsiC,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: hpC,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'No. HP (opsional)',
                          hintText: '08123456789',
                          prefixIcon: Icon(Icons.phone),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: driveC,
                        decoration: const InputDecoration(
                          labelText: 'Link Google Drive (opsional)',
                          prefixIcon: Icon(Icons.link),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      loading ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton.icon(
                  onPressed: loading
                      ? null
                      : () async {
                          final judul = judulC.text.trim();
                          final lokasi = lokasiC.text.trim();
                          final deskripsi = deskripsiC.text.trim();
                          final hp = normalisasiHp(hpC.text);
                          final drive = driveC.text.trim();

                          // VALIDASI (disamakan dengan constraint database)
                          if (judul.isEmpty ||
                              lokasi.isEmpty ||
                              deskripsi.isEmpty) {
                            pesan('Judul, lokasi, dan deskripsi wajib diisi');
                            return;
                          }
                          final adaBukti = fotoBytes != null ||
                              laporan?.fotoUrl != null ||
                              drive.isNotEmpty;
                          if (!adaBukti) {
                            pesan('Wajib ada foto atau link Google Drive');
                            return;
                          }
                          if (hp != null &&
                              !RegExp(r'^62[0-9]{7,13}$').hasMatch(hp)) {
                            pesan('Format nomor HP tidak valid');
                            return;
                          }
                          if (drive.isNotEmpty &&
                              !RegExp(
                                r'^https://(drive\.google\.com|docs\.google\.com|photos\.google\.com|photos\.app\.goo\.gl)/\S+$',
                                caseSensitive: false,
                              ).hasMatch(drive)) {
                            pesan('Link harus dari Google Drive / Photos');
                            return;
                          }

                          setDialogState(() => loading = true);

                          try {
                            if (laporan == null) {
                              await service.tambahLaporan(
                                penggunaId: widget.penggunaId,
                                judul: judul,
                                kategori: kategori,
                                status: status,
                                lokasi: lokasi,
                                deskripsi: deskripsi,
                                noHp: hp,
                                linkDrive: drive.isEmpty ? null : drive,
                                fotoBytes: fotoBytes,
                                fileName: fileName,
                              );
                            } else {
                              await service.editLaporan(
                                laporan: laporan,
                                judul: judul,
                                kategori: kategori,
                                status: status,
                                lokasi: lokasi,
                                deskripsi: deskripsi,
                                noHp: hp,
                                linkDrive: drive.isEmpty ? null : drive,
                                fotoBytes: fotoBytes,
                                fileName: fileName,
                              );
                            }

                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            refreshData();
                            pesan(
                              laporan == null
                                  ? 'Laporan berhasil ditambahkan'
                                  : 'Laporan berhasil diperbarui',
                              warna: Colors.green,
                            );
                          } catch (e) {
                            setDialogState(() => loading = false);
                            pesan('Terjadi kesalahan: $e', warna: Colors.red);
                          }
                        },
                  icon: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(loading ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    judulC.dispose();
    lokasiC.dispose();
    deskripsiC.dispose();
    hpC.dispose();
    driveC.dispose();
  }

  // KONFIRMASI HAPUS
  Future<void> konfirmasiHapus(Laporan l) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus Laporan'),
        content: Text('Yakin menghapus "${l.judul}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ya != true) return;

    try {
      await service.hapusLaporan(l);
      refreshData();
      pesan('Laporan dihapus', warna: Colors.green);
    } catch (e) {
      pesan('Gagal menghapus: $e', warna: Colors.red);
    }
  }

  Future<void> selesaikan(Laporan l) async {
    try {
      await service.tandaiSelesai(l);
      refreshData();
      pesan('Laporan ditandai selesai', warna: Colors.green);
    } catch (e) {
      pesan('Gagal: $e', warna: Colors.red);
    }
  }

  // DETAIL
  void lihatDetail(Laporan l) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.judul,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (l.fotoUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(l.fotoUrl!, fit: BoxFit.cover),
                ),
              const SizedBox(height: 12),
              Text('Status: ${l.status}'),
              Text('Kategori: ${l.kategori}'),
              Text('Lokasi: ${l.lokasi}'),
              if (l.noHp != null) Text('Kontak: ${l.noHp}'),
              if (l.linkDrive != null) Text('Drive: ${l.linkDrive}'),
              const SizedBox(height: 8),
              Text(l.deskripsi),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lost & Found BSI'),
        actions: [
          IconButton(onPressed: refreshData, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => bukaForm(),
        icon: const Icon(Icons.add),
        label: const Text('Lapor'),
      ),
      body: FutureBuilder<List<Laporan>>(
        future: dataLaporan,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final list = snapshot.data ?? [];
          if (list.isEmpty) {
            return const Center(child: Text('Belum ada laporan'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final l = list[i];
              final boleh = widget.isAdmin || l.penggunaId == widget.penggunaId;

              return Card(
                child: ListTile(
                  onTap: () => lihatDetail(l),
                  leading: CircleAvatar(
                    backgroundImage:
                        l.fotoUrl != null ? NetworkImage(l.fotoUrl!) : null,
                    child: l.fotoUrl == null
                        ? const Icon(Icons.inventory_2)
                        : null,
                  ),
                  title: Text(l.judul),
                  subtitle: Text('${l.status} • ${l.kategori}\n${l.lokasi}'),
                  isThreeLine: true,
                  trailing: boleh
                      ? PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') bukaForm(laporan: l);
                            if (v == 'selesai') selesaikan(l);
                            if (v == 'hapus') konfirmasiHapus(l);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                                value: 'selesai', child: Text('Tandai selesai')),
                            PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                          ],
                        )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}