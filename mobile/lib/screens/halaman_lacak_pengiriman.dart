import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../models/pesanan.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../services/layanan_api.dart';
import '../services/layanan_fcm.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/circle_icon_button.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/soft_card.dart';
import '../widgets/peta_rute_pengiriman_widget.dart';
import 'halaman_rincian_pesanan.dart';

/// Lacak pengiriman (design_mobile.md): header Navigasi, peta rute,
/// kartu estimasi + stepper progres, info kurir/resi, timeline log.
class HalamanLacakPengiriman extends StatefulWidget {
  final Pesanan pesanan;

  const HalamanLacakPengiriman({super.key, required this.pesanan});

  @override
  State<HalamanLacakPengiriman> createState() => _HalamanLacakPengirimanState();
}

class _HalamanLacakPengirimanState extends State<HalamanLacakPengiriman> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final PengendaliPetaRute _pengendaliPeta = PengendaliPetaRute();
  late Pesanan _pesananAktif;
  bool _sedangMuatUlang = false;

  @override
  void initState() {
    super.initState();
    _pesananAktif = widget.pesanan;
    _muatUlangPesanan();
    // Perbarui otomatis tanpa perlu refresh manual.
    // Push FCM = seketika; polling lambat hanya cadangan.
    _timerOtomatis = Timer.periodic(const Duration(seconds: 15), (_) {
      _muatUlangPesanan(senyap: true);
    });
    LayananFcm.sinyalPesanan.addListener(_saatSinyal);
  }

  void _saatSinyal() => _muatUlangPesanan(senyap: true);

  Timer? _timerOtomatis;

  Future<void> _muatUlangPesanan({bool senyap = false}) async {
    if (_sedangMuatUlang) return;
    _sedangMuatUlang = true;
    if (!senyap) _tampilan.perbarui(() {});
    final respon = await LayananApi.ambilRincianPesanan(_pesananAktif.id);
    if (!mounted) return;
    _sedangMuatUlang = false;
    if (respon.berhasil && respon.data is Map<String, dynamic>) {
      final baru = Pesanan.fromJson(respon.data as Map<String, dynamic>);
      final berubah =
          baru.status != _pesananAktif.status ||
          baru.indeksPemberhentian != _pesananAktif.indeksPemberhentian ||
          baru.rutePemberhentian.length !=
              _pesananAktif.rutePemberhentian.length ||
          baru.nomorResi != _pesananAktif.nomorResi ||
          baru.namaKurir != _pesananAktif.namaKurir;
      if (berubah || !senyap) {
        _tampilan.perbarui(() => _pesananAktif = baru);
        return;
      }
    }
    if (!senyap) _tampilan.perbarui(() {});
  }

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
          'Pesanan ${_pesananAktif.nomorPesanan} diterima dan menunggu proses pengiriman.',
      aktif: status != 'diproses' && status != 'dikirim' && status != 'selesai',
    ));

    return daftar;
  }

  @override
  void dispose() {
    _timerOtomatis?.cancel();
    LayananFcm.sinyalPesanan.removeListener(_saatSinyal);
    _tampilan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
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

        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          header: HeaderNavigasi(
            judul: _judulAppBar,
            onKembali: () => Navigator.pop(context),
            aksiKanan: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleIconButton(
                  ikon: _sedangMuatUlang
                      ? Icons.hourglass_empty_rounded
                      : Icons.refresh_rounded,
                  tooltip: 'Perbarui posisi kurir',
                  onTap: _sedangMuatUlang ? null : _muatUlangPesanan,
                ),
                const SizedBox(width: AppSpace.s8),
                CircleIconButton(
                  ikon: Icons.help_outline_rounded,
                  tooltip: 'Bantuan pengiriman',
                  onTap: () {
                    AppToast.tampilkan(
                      context,
                      pesan:
                          'Hubungi CS Toko ME melalui menu Chat jika ada kendala pengiriman.',
                      ikon: Icons.chat_bubble_outline_rounded,
                    );
                  },
                ),
              ],
            ),
          ),
          body: Stack(
            children: [
              // Peta jalur penuh di latar belakang — seluruh area di atas sheet 100% interaktif
              Positioned.fill(
                child: PetaRutePengirimanWidget(
                  key: ValueKey(
                    'peta_${_pesananAktif.id}_${_pesananAktif.indeksPemberhentian}_${rute.length}',
                  ),
                  latAsal: latAsal,
                  lngAsal: lngAsal,
                  latTujuan: latTujuan,
                  lngTujuan: lngTujuan,
                  labelAsal: rute.isNotEmpty
                      ? rute.first.nama
                      : 'Gudang Toko ME (Bandung)',
                  labelTujuan: rute.isNotEmpty
                      ? rute.last.nama
                      : '${_pesananAktif.namaPenerima} (${tujuan.kota})',
                  labelTruk: _labelTooltipTruk,
                  progres: _progresRute,
                  titikPemberhentian: rute,
                  indeksAktif: _pesananAktif.indeksPemberhentian,
                  pengendali: _pengendaliPeta,
                ),
              ),

              // Sheet kartu pelacakan yang bisa ditarik/scroll ke atas menutupi peta
              DraggableScrollableSheet(
                initialChildSize: 0.54,
                minChildSize: 0.32,
                maxChildSize: 0.92,
                builder: (context, scrollController) => Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.panel),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 24,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpace.s12),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: AppColors.divider,
                          borderRadius: AppRadius.pillAll,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _muatUlangPesanan,
                          color: AppColors.primary,
                          child: ListView(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(
                              AppSpace.layar,
                              AppSpace.s8,
                              AppSpace.layar,
                              AppSpace.s24,
                            ),
                            children: [
                      // Kartu estimasi + stepper
                      FadeSlideIn(
                        dari: const Offset(0, 20),
                        child: SoftCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pesananAktif.status == 'selesai'
                                    ? _estimasiTiba
                                    : 'Estimasi tiba: $_estimasiTiba',
                                style: AppText.title.copyWith(
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(height: AppSpace.s16),
                              _bangunStepperProgres(),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s12),

                      // Jaminan tiba
                      FadeSlideIn(
                        delay: MotionDur.staggerJudul,
                        dari: const Offset(0, 16),
                        child: SoftCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s16,
                            vertical: AppSpace.s12,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                size: 20,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: AppSpace.s12),
                              Expanded(
                                child: Text(
                                  'Jaminan Toko ME: pantau perjalanan paket hingga tiba di tangan Anda.',
                                  style: AppText.caption.copyWith(
                                    height: 1.35,
                                    color: AppColors.onSurfaceMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s12),

                      // Info kurir + timeline
                      FadeSlideIn(
                        delay: MotionDur.staggerJudul * 2,
                        dari: const Offset(0, 20),
                        child: SoftCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: AppRadius.thumbAll,
                                    child: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: fotoProdukPertama != null &&
                                              fotoProdukPertama.isNotEmpty
                                          ? FotoDummy.bangunGambar(
                                              url: fotoProdukPertama,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              color: AppColors.surfaceMuted,
                                              child: const Icon(
                                                Icons.checkroom_outlined,
                                                color: AppColors.onSurfaceMuted,
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpace.s12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _pesananAktif.namaKurir ?? 'Kurir Toko ME',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.title,
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Clipboard.setData(
                                              ClipboardData(text: resi),
                                            );
                                            AppToast.tampilkan(
                                              context,
                                              pesan: 'Resi $resi disalin.',
                                              ikon: Icons.copy_rounded,
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: AppSpace.s2,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    resi,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: AppText.caption,
                                                  ),
                                                ),
                                                const SizedBox(width: AppSpace.s4),
                                                const Icon(
                                                  Icons.copy_rounded,
                                                  size: 13,
                                                  color: AppColors.onSurfaceMuted,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpace.s8),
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
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpace.s12,
                                        vertical: AppSpace.s8,
                                      ),
                                      minimumSize: Size.zero,
                                      side: const BorderSide(
                                        color: AppColors.divider,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: Text(
                                      'Rincian',
                                      style: AppText.caption.copyWith(
                                        color: AppColors.onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: AppSpace.s24),

                              // Timeline log pengiriman
                              ...List.generate(timeline.length, (i) {
                                final item = timeline[i];
                                final terakhir = i == timeline.length - 1;
                                return IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 76,
                                        child: Text(
                                          item.waktu,
                                          style: AppText.label.copyWith(
                                            fontSize: 11,
                                            color: item.aktif
                                                ? AppColors.success
                                                : AppColors.onSurfaceMuted,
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
                                                  ? AppColors.success
                                                  : AppColors.divider,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          if (!terakhir)
                                            Expanded(
                                              child: Container(
                                                width: 1.5,
                                                color: AppColors.divider,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: AppSpace.s12),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: AppSpace.s16,
                                          ),
                                          child: Text(
                                            item.keterangan,
                                            style: AppText.body.copyWith(
                                              fontSize: 13,
                                              height: 1.4,
                                              color: item.aktif
                                                  ? AppColors.success
                                                  : AppColors.onSurfaceMuted,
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
                      ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bangunStepperProgres() {
    final tahap = _tahapAktif;
    return Row(
      children: [
        _itemStepper(
          icon: Icons.inventory_2_outlined,
          label: 'Sedang dikirim',
          aktif: tahap >= 1,
        ),
        Expanded(
          child: Container(
            height: 1.5,
            margin: const EdgeInsets.only(bottom: 18),
            color: tahap >= 2 ? AppColors.success : AppColors.divider,
          ),
        ),
        _itemStepper(
          icon: Icons.local_shipping_outlined,
          label: 'Menuju alamatmu',
          aktif: tahap >= 2,
        ),
        Expanded(
          child: Container(
            height: 1.5,
            margin: const EdgeInsets.only(bottom: 18),
            color: tahap >= 3 ? AppColors.success : AppColors.divider,
          ),
        ),
        _itemStepper(
          icon: Icons.check_circle_outline_rounded,
          label: 'Pesanan tiba',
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
    final warna = aktif ? AppColors.success : AppColors.onSurfaceMuted;
    return Flexible(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: warna),
          const SizedBox(height: AppSpace.s4),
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
}
