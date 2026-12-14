class Laporan {
  final int id;
  final int penggunaId;
  final String judul;
  final String kategori;
  final String status;
  final String lokasi;
  final String deskripsi;
  final String? noHp;
  final String? fotoUrl;
  final String? fotoPath;
  final String? linkDrive;
  final bool selesai;
  final String? tanggalSelesai;
  final String? createdAt;

  Laporan({
    required this.id,
    required this.penggunaId,
    required this.judul,
    required this.kategori,
    required this.status,
    required this.lokasi,
    required this.deskripsi,
    this.noHp,
    this.fotoUrl,
    this.fotoPath,
    this.linkDrive,
    this.selesai = false,
    this.tanggalSelesai,
    this.createdAt,
  });

  factory Laporan.fromJson(Map<String, dynamic> json) {
    return Laporan(
      id: (json['id'] as num).toInt(),
      penggunaId: (json['pengguna_id'] as num).toInt(),
      judul: json['judul'] as String,
      kategori: json['kategori'] as String,
      status: json['status'] as String,
      lokasi: json['lokasi'] as String,
      deskripsi: json['deskripsi'] as String,
      noHp: json['no_hp'] as String?,
      fotoUrl: json['foto_url'] as String?,
      fotoPath: json['foto_path'] as String?,
      linkDrive: json['link_drive'] as String?,
      selesai: (json['selesai'] as bool?) ?? false,
      tanggalSelesai: json['tanggal_selesai'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}