import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../models/pesanan.dart';
import '../services/layanan_api.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/peta_rute_pengiriman_widget.dart';
import 'halaman_rincian_pesanan.dart';

class HalamanLacakPengiriman extends StatefulWidget {
  final Pesanan pesanan;

  const HalamanLacakPengiriman({super.key, required this.pesanan});

  @override
  State<HalamanLacakPengiriman> createState() => _HalamanLacakPengirimanState();
}

class _HalamanLacakPengirimanState extends State<HalamanLacakPengiriman> {
  final PengendaliPetaRute _pengendaliPeta = PengendaliPetaRute();
  late Pesanan _pesananAktif;
  bool _sedangMuatUlang = false;

  @override
  void initState() {
    super.initState();
    _pesananAktif = widget.pesanan;
    _muatUlangPesanan();
  }

  Future<void> _muatUlangPesanan() async {
    if (_sedangMuatUlang) return;
    setState(() => _sedangMuatUlang = true);
    final respon = await LayananApi.ambilRincianPesanan(_pesananAktif.id);
    if (!mounted) return;
    setState(() {
      _sedangMuatUlang = false;
      if (respon.berhasil && respon.data is Map<String, dynamic>) {
        _pesananAktif = Pesanan.fromJson(respon.data as Map<String, dynamic>);
      }
    });
  }

  static const Color _aksenOranye = Color(0xFFEE4D2D);
  static const Color _aksenTeal = Color(0xFF00887A);

  /// Lookup koordinat kota utama Indonesia dari teks alamat pengiriman.
  ({double lat, double lng, String kota}) _deteksiKoordinatTujuan(String alamat) {
    final lower = alamat.toLowerCase();
    const petaKota = <String, ({double lat, double lng, String kota})>{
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

    for (final entry in petaKota.entries) {
      if (lower.contains(entry.key)) {
        return entry.value;
      }
    }
    return (lat: -7.9666, lng: 112.6326, kota: 'Alamat Tujuan');
  }

  double get _progresRute {
    final rute = _pesananAktif.rutePemberhentian;
    if (rute.length >= 2) {
      final idx = _pesananAktif.indeksPemberhentian.clamp(0, rute.length - 1);
      return idx / (rute.length - 1);
    }
    switch (_pesananAktif.status) {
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

  String get _judulAppBar {
    switch (_pesananAktif.status) {
      case 'selesai':
        return 'Pesanan Tiba';
      case 'dikirim':
        return 'Sedang Dikirim';
      case 'diproses':
        return 'Sedang Dikemas';
      case 'dibatalkan':
        return 'Pesanan Dibatalkan';
      default:
        return 'Menunggu Pengiriman';
    }
  }

  String get _labelTooltipTruk {
    final rute = _pesananAktif.rutePemberhentian;
    if (rute.isNotEmpty) {
      final idx = _pesananAktif.indeksPemberhentian.clamp(0, rute.length - 1);
      return rute[idx].nama;
    }
    switch (_pesananAktif.status) {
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

  int get _tahapAktif {
    switch (_pesananAktif.status) {
      case 'selesai':
        return 3;
      case 'dikirim':
        return 2;
      default:
        return 1;
    }
  }

  String get _estimasiTiba {
    if (_pesananAktif.status == 'selesai') {
      return 'Paket telah diterima di alamat tujuan';
    }
    final awal = DateTime.now().add(const Duration(days: 1));
    final akhir = DateTime.now().add(const Duration(days: 2));
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${awal.day} ${bulan[awal.month - 1]} – ${akhir.day} ${bulan[akhir.month - 1]}';
  }

  List<({String waktu, String keterangan, bool aktif})> _bangunTimeline(
    String kotaTujuan,
  ) {
    final rute = _pesananAktif.rutePemberhentian;
    if (rute.isNotEmpty) {
      final idxAktif = _pesananAktif.indeksPemberhentian.clamp(0, rute.length - 1);
      final daftar = <({String waktu, String keterangan, bool aktif})>[];
      for (int i = idxAktif; i >= 0; i--) {
        final pos = rute[i];
        daftar.add((
          waktu: pos.waktu ?? (i == idxAktif ? 'Saat ini' : 'Selesai'),
          keterangan: '${pos.nama}${pos.kota.isNotEmpty ? ' (${pos.kota})' : ''} — ${pos.keterangan}',
          aktif: i == idxAktif,
        ));
      }
      return daftar;
    }

    final status = _pesananAktif.status;
    final kurir = _pesananAktif.namaKurir ?? 'Kurir Toko ME';
    final daftar = <({String waktu, String keterangan, bool aktif})>[];

    if (status == 'selesai') {
      daftar.add((
        waktu: 'Tiba',
        keterangan:
            'Paket telah diterima oleh ${_pesananAktif.namaPenerima} di $kotaTujuan.',
        aktif: true,
      ));
    }

    if (status == 'dikirim' || status == 'selesai') {
      daftar.add((
        waktu: 'Dalam Perjalanan',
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
          'Pesanan ${_pesananAktif.nomorPesanan} diterima dan menunggu proses pengiriman.',
      aktif: status != 'diproses' && status != 'dikirim' && status != 'selesai',
    ));

    return daftar;
  }

  @override
  Widget build(BuildContext context) {
    final tujuan = _deteksiKoordinatTujuan(_pesananAktif.alamat);
    final rute = _pesananAktif.rutePemberhentian;
    final latAsal = rute.isNotEmpty ? rute.first.lat : -6.9175;
    final lngAsal = rute.isNotEmpty ? rute.first.lng : 107.6191;
    final latTujuan = rute.isNotEmpty ? rute.last.lat : tujuan.lat;
    final lngTujuan = rute.isNotEmpty ? rute.last.lng : tujuan.lng;
    final timeline = _bangunTimeline(tujuan.kota);
    final resi = _pesananAktif.nomorResi ?? _pesananAktif.nomorPesanan;
    final gambarMentah = _pesananAktif.detail?.isNotEmpty == true
        ? _pesananAktif.detail!.first.gambar
        : null;
    final fotoProdukPertama = (gambarMentah != null && gambarMentah.isNotEmpty)
        ? (gambarMentah.startsWith('http')
              ? gambarMentah
              : '${Konstan.storageUrl}/$gambarMentah')
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: _aksenOranye),
        ),
        title: Text(
          _judulAppBar,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Color(0xFF222222),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui Posisi Kurir',
            onPressed: _sedangMuatUlang ? null : _muatUlangPesanan,
            icon: _sedangMuatUlang
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _aksenOranye,
                    ),
                  )
                : const Icon(Icons.refresh_rounded, color: _aksenOranye),
          ),
          IconButton(
            tooltip: 'Bantuan Pengiriman',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Hubungi CS Toko ME melalui menu Chat jika ada kendala pengiriman.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.help_outline_rounded, color: _aksenOranye),
          ),
        ],
      ),
      body: Column(
        children: [
          // Bagian Atas: Peta Jalur Pengiriman Elegan
          SizedBox(
            height: (MediaQuery.of(context).size.height * 0.40).clamp(180.0, 360.0),
            width: double.infinity,
            child: PetaRutePengirimanWidget(
              key: ValueKey('peta_${_pesananAktif.id}_${_pesananAktif.indeksPemberhentian}_${rute.length}'),
              latAsal: latAsal,
              lngAsal: lngAsal,
              latTujuan: latTujuan,
              lngTujuan: lngTujuan,
              labelAsal: rute.isNotEmpty ? rute.first.nama : 'Gudang Toko ME (Bandung)',
              labelTujuan: rute.isNotEmpty ? rute.last.nama : '${_pesananAktif.namaPenerima} (${tujuan.kota})',
              labelTruk: _labelTooltipTruk,
              progres: _progresRute,
              titikPemberhentian: rute,
              indeksAktif: _pesananAktif.indeksPemberhentian,
              pengendali: _pengendaliPeta,
            ),
          ),

          // Bagian Bawah: Kartu Estimasi, Progres, Kurir, & Timeline
          Expanded(
            child: RefreshIndicator(
              onRefresh: _muatUlangPesanan,
              color: _aksenOranye,
              child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                // Kartu 1: Estimasi Tiba + 3-Step Progres
                _kartuPutih(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _pesananAktif.status == 'selesai'
                            ? _estimasiTiba
                            : 'Estimasi tiba: $_estimasiTiba',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _aksenTeal,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _bangunStepperProgres(),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Kartu 2: Jaminan Tiba
                _kartuPutih(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 20,
                        color: _aksenTeal,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Jaminan Toko ME: Pantau perjalanan paket secara akurat hingga tiba di tangan Anda.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Kartu 3: Info Kurir, Resi, Rincian Pesanan, & Timeline
                _kartuPutih(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: fotoProdukPertama != null &&
                                      fotoProdukPertama.isNotEmpty
                                  ? FotoDummy.bangunGambar(
                                      url: fotoProdukPertama,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: const Color(0xFFF3F4F6),
                                      child: const Icon(
                                        Icons.checkroom_outlined,
                                        color: Color(0xFF374151),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _pesananAktif.namaKurir ?? 'Kurir Toko ME',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF222222),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                GestureDetector(
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: resi),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Resi $resi disalin'),
                                        behavior: SnackBarBehavior.floating,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          resi,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.copy_rounded,
                                        size: 13,
                                        color: Colors.grey.shade500,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => HalamanRincianPesanan(
                                    pesananId: _pesananAktif.id,
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.grey.shade300),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: const Text(
                              'Rincian Pesanan',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF333333),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24, color: Color(0xFFEEEEEE)),

                      // Timeline Log Pengiriman
                      ...List.generate(timeline.length, (i) {
                        final item = timeline[i];
                        final terakhir = i == timeline.length - 1;
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 64,
                                child: Text(
                                  item.waktu,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: item.aktif
                                        ? _aksenTeal
                                        : Colors.grey.shade500,
                                    fontWeight: item.aktif
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              Column(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    margin: const EdgeInsets.only(top: 3),
                                    decoration: BoxDecoration(
                                      color: item.aktif
                                          ? _aksenTeal
                                          : Colors.grey.shade300,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  if (!terakhir)
                                    Expanded(
                                      child: Container(
                                        width: 1.5,
                                        color: Colors.grey.shade200,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Text(
                                    item.keterangan,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: item.aktif
                                          ? _aksenTeal
                                          : Colors.grey.shade700,
                                      fontWeight: item.aktif
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bangunStepperProgres() {
    final tahap = _tahapAktif;
    return Row(
      children: [
        _itemStepper(
          icon: Icons.inventory_2_outlined,
          label: 'Sedang Dikirim',
          aktif: tahap >= 1,
        ),
        Expanded(
          child: Container(
            height: 1.5,
            margin: const EdgeInsets.only(bottom: 18),
            color: tahap >= 2 ? _aksenTeal : Colors.grey.shade300,
          ),
        ),
        _itemStepper(
          icon: Icons.local_shipping_outlined,
          label: 'Menuju Alamatmu',
          aktif: tahap >= 2,
        ),
        Expanded(
          child: Container(
            height: 1.5,
            margin: const EdgeInsets.only(bottom: 18),
            color: tahap >= 3 ? _aksenTeal : Colors.grey.shade300,
          ),
        ),
        _itemStepper(
          icon: Icons.check_circle_outline_rounded,
          label: 'Pesanan Tiba',
          aktif: tahap >= 3,
        ),
      ],
    );
  }

  Widget _itemStepper({
    required IconData icon,
    required String label,
    required bool aktif,
  }) {
    final warna = aktif ? _aksenTeal : Colors.grey.shade400;
    return Flexible(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: warna),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuPutih({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(14),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}
