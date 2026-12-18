import '../constants.dart';

class Pesanan {
  final int id;
  final String nomorPesanan;
  final String status;
  final int subtotal;
  final int ongkir;
  final int biayaPenanganan;
  final int diskon;
  final String? kodePromo;
  final int total;
  final String namaPenerima;
  final String? teleponPenerima;
  final String alamat;
  final String? catatan;
  final String? namaKurir;
  final String? metodePembayaran;
  final String? metodeKode;
  final bool isCod;
  final bool fallbackCodTersedia;
  final String? snapToken;
  final String? redirectUrl;
  final String? qrUrl;
  final String? qrString;
  final String? createdAt;
  final String? nomorResi;
  final String? urlLacak;
  final String? dikirimPada;
  final ReturPesanan? retur;
  final bool returTersedia;
  final String? batasRetur;
  final List<DetailPesanan>? detail;
  final List<TitikPemberhentian> rutePemberhentian;
  final int indeksPemberhentian;

  Pesanan({
    required this.id,
    required this.nomorPesanan,
    required this.status,
    required this.subtotal,
    required this.ongkir,
    this.biayaPenanganan = 0,
    this.diskon = 0,
    this.kodePromo,
    required this.total,
    required this.namaPenerima,
    this.teleponPenerima,
    required this.alamat,
    this.catatan,
    this.namaKurir,
    this.metodePembayaran,
    this.metodeKode,
    this.isCod = false,
    this.fallbackCodTersedia = false,
    this.snapToken,
    this.redirectUrl,
    this.qrUrl,
    this.qrString,
    this.createdAt,
    this.nomorResi,
    this.urlLacak,
    this.dikirimPada,
    this.retur,
    this.returTersedia = false,
    this.batasRetur,
    this.detail,
    this.rutePemberhentian = const [],
    this.indeksPemberhentian = 0,
  });

  factory Pesanan.fromJson(Map<String, dynamic> json) {
    final token = json['snap_token'] as String?;
    final rawRedirect = json['redirect_url'] as String?;
    final computedRedirect = (rawRedirect != null && rawRedirect.isNotEmpty)
        ? rawRedirect
        : (token != null && token.isNotEmpty
              ? '${Konstan.midtransRedirectBase}/$token'
              : null);

    final bool isCod =
        json['is_cod'] == true ||
        (json['metode_pembayaran']?.toString().toLowerCase().contains(
              'tunai',
            ) ??
            false) ||
        (json['metode_pembayaran']?.toString().toLowerCase().contains('cod') ??
            false) ||
        (json['metode_kode']?.toString().toLowerCase().contains('cod') ??
            false) ||
        (json['metode_kode']?.toString().toLowerCase().contains('tunai') ??
            false);

    return Pesanan(
      id: json['id'] ?? 0,
      nomorPesanan: json['nomor_pesanan'] ?? '',
      status: json['status'] ?? '',
      subtotal: json['subtotal'] ?? 0,
      ongkir: json['ongkir'] ?? 0,
      biayaPenanganan: json['biaya_penanganan'] ?? 0,
      diskon: json['diskon'] ?? 0,
      kodePromo: json['kode_promo']?.toString(),
      total: json['total'] ?? 0,
      namaPenerima: json['nama_penerima'] ?? '',
      teleponPenerima: json['telepon_penerima']?.toString(),
      alamat: json['alamat'] ?? '',
      catatan: json['catatan'],
      namaKurir: json['nama_kurir'],
      metodePembayaran: json['metode_pembayaran'],
      metodeKode: json['metode_kode'],
      isCod: isCod,
      fallbackCodTersedia: json['fallback_cod_tersedia'] ?? false,
      snapToken: token,
      redirectUrl: computedRedirect,
      qrUrl: json['qr_url'],
      qrString: json['qr_string'],
      createdAt: json['created_at'],
      nomorResi: json['nomor_resi'] as String?,
      urlLacak: json['url_lacak'] as String?,
      dikirimPada: json['dikirim_pada'] as String?,
      retur: json['retur'] is Map<String, dynamic>
          ? ReturPesanan.fromJson(json['retur'] as Map<String, dynamic>)
          : null,
      returTersedia: json['retur_tersedia'] == true,
      batasRetur: json['batas_retur'] as String?,
      detail: json['detail'] != null
          ? (json['detail'] as List)
                .map((d) => DetailPesanan.fromJson(d))
                .toList()
          : null,
      rutePemberhentian: json['rute_pemberhentian'] is List
          ? (json['rute_pemberhentian'] as List)
                .whereType<Map<String, dynamic>>()
                .map(TitikPemberhentian.fromJson)
                .toList()
          : const [],
      indeksPemberhentian: (json['indeks_pemberhentian'] as num?)?.toInt() ?? 0,
    );
  }
}

class TitikPemberhentian {
  final String nama;
  final String kota;
  final double lat;
  final double lng;
  final String keterangan;
  final String? waktu;

  const TitikPemberhentian({
    required this.nama,
    required this.kota,
    required this.lat,
    required this.lng,
    required this.keterangan,
    this.waktu,
  });

  factory TitikPemberhentian.fromJson(Map<String, dynamic> json) {
    return TitikPemberhentian(
      nama: json['nama']?.toString() ?? '',
      kota: json['kota']?.toString() ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? -6.9175,
      lng: (json['lng'] as num?)?.toDouble() ?? 107.6191,
      keterangan: json['keterangan']?.toString() ?? '',
      waktu: json['waktu']?.toString(),
    );
  }
}

class DetailPesanan {
  final int id;
  final int? produkId;
  final int? varianId;
  final String namaProduk;
  final String ukuran;
  final String warna;
  final int hargaSatuan;
  final int jumlah;
  final int subtotal;
  final String? gambar;

  DetailPesanan({
    required this.id,
    this.produkId,
    this.varianId,
    required this.namaProduk,
    required this.ukuran,
    required this.warna,
    required this.hargaSatuan,
    required this.jumlah,
    required this.subtotal,
    this.gambar,
  });

  factory DetailPesanan.fromJson(Map<String, dynamic> json) {
    return DetailPesanan(
      id: json['id'] ?? 0,
      produkId: json['produk_id'],
      varianId: json['varian_id'],
      namaProduk: json['nama_produk'] ?? '',
      ukuran: json['ukuran'] ?? '',
      warna: json['warna'] ?? '',
      hargaSatuan: json['harga_satuan'] ?? 0,
      jumlah: json['jumlah'] ?? 0,
      subtotal: json['subtotal'] ?? 0,
      gambar: json['gambar'],
    );
  }
}

/// Pengajuan retur & refund untuk satu pesanan.
class ReturPesanan {
  final int id;
  final String status;
  final String statusLabel;
  final String alasan;
  final String alasanLabel;
  final String keterangan;
  final String namaBank;
  final String nomorRekening; // sudah disamarkan server (••••1234)
  final String namaPemilikRekening;
  final String? catatanAdmin;
  final int? jumlahRefund;
  final String? diajukanPada;

  const ReturPesanan({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.alasan,
    required this.alasanLabel,
    required this.keterangan,
    required this.namaBank,
    required this.nomorRekening,
    required this.namaPemilikRekening,
    this.catatanAdmin,
    this.jumlahRefund,
    this.diajukanPada,
  });

  /// Alasan yang diterima server (kunci => label).
  static const Map<String, String> daftarAlasan = {
    'ukuran_tidak_sesuai': 'Ukuran tidak sesuai',
    'barang_rusak': 'Barang rusak / cacat',
    'barang_salah': 'Barang yang diterima salah',
    'tidak_sesuai_deskripsi': 'Tidak sesuai deskripsi / foto',
    'lainnya': 'Lainnya',
  };

  bool get selesai => status == 'dana_dikembalikan' || status == 'ditolak';

  factory ReturPesanan.fromJson(Map<String, dynamic> json) {
    return ReturPesanan(
      id: json['id'] ?? 0,
      status: json['status'] ?? '',
      statusLabel: json['status_label'] ?? json['status'] ?? '',
      alasan: json['alasan'] ?? '',
      alasanLabel: json['alasan_label'] ?? json['alasan'] ?? '',
      keterangan: json['keterangan'] ?? '',
      namaBank: json['nama_bank'] ?? '',
      nomorRekening: json['nomor_rekening'] ?? '',
      namaPemilikRekening: json['nama_pemilik_rekening'] ?? '',
      catatanAdmin: json['catatan_admin'] as String?,
      jumlahRefund: json['jumlah_refund'] as int?,
      diajukanPada: json['diajukan_pada'] as String?,
    );
  }
}
