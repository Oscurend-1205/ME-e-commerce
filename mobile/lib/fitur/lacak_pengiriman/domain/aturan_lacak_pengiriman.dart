import '../../../models/pesanan.dart';

typedef KoordinatTujuan = ({double lat, double lng, String kota});
typedef ItemTimeline = ({String waktu, String keterangan, bool aktif});

/// Aturan murni layar Lacak Pengiriman (tanpa Flutter, tanpa jaringan).
class AturanLacakPengiriman {
  AturanLacakPengiriman._();

  static const KoordinatTujuan tujuanBawaan = (
    lat: -7.9666,
    lng: 112.6326,
    kota: 'Alamat Tujuan',
  );

  static const Map<String, KoordinatTujuan> _petaKota = {
    'malang': (lat: -7.9666, lng: 112.6326, kota: 'Kota Malang'),
    'surabaya': (lat: -7.2575, lng: 112.7521, kota: 'Surabaya'),
    'semarang': (lat: -6.9667, lng: 110.4167, kota: 'Kota Semarang'),
    'yogyakarta': (lat: -7.7956, lng: 110.3695, kota: 'DI Yogyakarta'),
    'jogja': (lat: -7.7956, lng: 110.3695, kota: 'DI Yogyakarta'),
    'solo': (lat: -7.5755, lng: 110.8243, kota: 'Surakarta'),
    'bandung': (lat: -6.9175, lng: 107.6191, kota: 'Kota Bandung'),
    'jakarta': (lat: -6.2088, lng: 106.8456, kota: 'DKI Jakarta'),
    'bekasi': (lat: -6.2383, lng: 106.9756, kota: 'Bekasi'),
    'tangerang': (lat: -6.1783, lng: 106.6319, kota: 'Tangerang'),
    'depok': (lat: -6.4025, lng: 106.7942, kota: 'Depok'),
    'bogor': (lat: -6.5971, lng: 106.8060, kota: 'Bogor'),
    'medan': (lat: 3.5952, lng: 98.6722, kota: 'Medan'),
    'makassar': (lat: -5.1477, lng: 119.4327, kota: 'Makassar'),
    'denpasar': (lat: -8.6705, lng: 115.2126, kota: 'Denpasar'),
    'bali': (lat: -8.6705, lng: 115.2126, kota: 'Bali'),
    'palembang': (lat: -2.9761, lng: 104.7754, kota: 'Palembang'),
  };

  /// Koordinat kota utama Indonesia dari teks alamat pengiriman.
  static KoordinatTujuan deteksiKoordinatTujuan(String alamat) {
    final lower = alamat.toLowerCase();
    for (final entry in _petaKota.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return tujuanBawaan;
  }

  /// Apakah data baru cukup berbeda untuk memicu render ulang (pemuatan senyap).
  static bool adaPerubahan(Pesanan lama, Pesanan baru) =>
      baru.status != lama.status ||
      baru.indeksPemberhentian != lama.indeksPemberhentian ||
      baru.rutePemberhentian.length != lama.rutePemberhentian.length ||
      baru.nomorResi != lama.nomorResi ||
      baru.namaKurir != lama.namaKurir;

  static double progresRute(Pesanan p) {
    final rute = p.rutePemberhentian;
    if (rute.length >= 2) {
      final idx = p.indeksPemberhentian.clamp(0, rute.length - 1);
      return idx / (rute.length - 1);
    }
    switch (p.status) {
      case 'selesai':
        return 1.0;
      case 'dikirim':
        return 0.52;
      case 'diproses':
        return 0.12;
      default:
        return 0.04;
    }
  }

  static String judulAppBar(Pesanan p) {
    switch (p.status) {
      case 'selesai':
        return 'Pesanan tiba';
      case 'dikirim':
        return 'Sedang dikirim';
      case 'diproses':
        return 'Sedang dikemas';
      case 'dibatalkan':
        return 'Pesanan dibatalkan';
      default:
        return 'Menunggu pengiriman';
    }
  }

  static String labelTooltipTruk(Pesanan p) {
    final rute = p.rutePemberhentian;
    if (rute.isNotEmpty) {
      final idx = p.indeksPemberhentian.clamp(0, rute.length - 1);
      return rute[idx].nama;
    }
    switch (p.status) {
      case 'selesai':
        return 'Paket telah tiba';
      case 'dikirim':
        return 'Menuju alamatmu';
      case 'diproses':
        return 'Memproses pesanan';
      default:
        return 'Menunggu kurir';
    }
  }

  /// Tahap stepper: 1 = dikirim/dikemas, 2 = menuju alamat, 3 = tiba.
  static int tahapAktif(Pesanan p) {
    switch (p.status) {
      case 'selesai':
        return 3;
      case 'dikirim':
        return 2;
      default:
        return 1;
    }
  }

  static const _bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Estimasi tiba: 1–2 hari dari [sekarang].
  static String estimasiTiba(Pesanan p, DateTime sekarang) {
    if (p.status == 'selesai') return 'Paket telah diterima di alamat tujuan';
    final awal = sekarang.add(const Duration(days: 1));
    final akhir = sekarang.add(const Duration(days: 2));
    return '${awal.day} ${_bulan[awal.month - 1]} – ${akhir.day} ${_bulan[akhir.month - 1]}';
  }

  static List<ItemTimeline> bangunTimeline(Pesanan p, String kotaTujuan) {
    final rute = p.rutePemberhentian;
    if (rute.isNotEmpty) {
      final idxAktif = p.indeksPemberhentian.clamp(0, rute.length - 1);
      final daftar = <ItemTimeline>[];
      for (int i = idxAktif; i >= 0; i--) {
        final pos = rute[i];
        daftar.add((
          waktu: pos.waktu ?? (i == idxAktif ? 'Saat ini' : 'Selesai'),
          keterangan:
              '${pos.nama}${pos.kota.isNotEmpty ? ' (${pos.kota})' : ''} — ${pos.keterangan}',
          aktif: i == idxAktif,
        ));
      }
      return daftar;
    }

    final status = p.status;
    final kurir = p.namaKurir ?? 'Kurir Toko ME';
    final daftar = <ItemTimeline>[];

    if (status == 'selesai') {
      daftar.add((
        waktu: 'Tiba',
        keterangan:
            'Paket telah diterima oleh ${p.namaPenerima} di $kotaTujuan.',
        aktif: true,
      ));
    }

    if (status == 'dikirim' || status == 'selesai') {
      daftar.add((
        waktu: 'Dalam perjalanan',
        keterangan:
            'Pesanan dikirim dari Gudang Toko ME Bandung menuju $kotaTujuan via $kurir.',
        aktif: status == 'dikirim',
      ));
    }

    if (status == 'diproses' || status == 'dikirim' || status == 'selesai') {
      daftar.add((
        waktu: 'Dikemas',
        keterangan:
            'Toko ME sedang menyiapkan dan mengemas paket pesanan Anda.',
        aktif: status == 'diproses',
      ));
    }

    daftar.add((
      waktu: 'Dibuat',
      keterangan:
          'Pesanan ${p.nomorPesanan} diterima dan menunggu proses pengiriman.',
      aktif: status != 'diproses' && status != 'dikirim' && status != 'selesai',
    ));

    return daftar;
  }

  /// URL foto produk pertama (kosong → null). [urlPenyimpanan] = basis storage.
  static String? fotoProdukPertama(Pesanan p, String urlPenyimpanan) {
    final mentah = p.detail?.isNotEmpty == true ? p.detail!.first.gambar : null;
    if (mentah == null || mentah.isEmpty) return null;
    return mentah.startsWith('http') ? mentah : '$urlPenyimpanan/$mentah';
  }
}
