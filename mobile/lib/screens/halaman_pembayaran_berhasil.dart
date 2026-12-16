import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../enums.dart';
import '../models/pesanan.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../services/layanan_api.dart';
import '../services/state_pengguna.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/komponen_header.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/peta_leaflet_widget.dart';
import '../widgets/soft_card.dart';
import 'halaman_rincian_pesanan.dart';
import '../services/pengendali_tampilan.dart';

/// Pembayaran berhasil (design_mobile.md): header Navigasi, ikon sukses
/// circular, ucapan terima kasih, nomor pesanan, rincian, CTA detail.
class HalamanPembayaranBerhasil extends StatefulWidget {
  final int pesananId;

  const HalamanPembayaranBerhasil({super.key, required this.pesananId});

  @override
  State<HalamanPembayaranBerhasil> createState() =>
      _HalamanPembayaranBerhasilState();
}

class _HalamanPembayaranBerhasilState extends State<HalamanPembayaranBerhasil> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  String _pesanGalat = '';
  Pesanan? _pesanan;

  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _muatPesanan();
    // Segarkan badge keranjang: keranjang sudah dikosongkan server saat
    // checkout, jadi badge dihitung ulang agar sesuai keadaan terbaru.
    StatePengguna.sinkronkanKeranjang();
    StatePengguna.triggerRefreshKatalog();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  Future<void> _muatPesanan() async {
    _tampilan.perbarui(() => _keadaan = KeadaanMuat.memuat);

    final respon = await LayananApi.ambilRincianPesanan(widget.pesananId);

    if (!mounted) return;

    if (respon.berhasil && respon.data != null) {
      var pesananObj = Pesanan.fromJson(respon.data as Map<String, dynamic>);

      // Status lunas hanya ditentukan server dari Midtrans. Bila masih
      // 'menunggu_pembayaran', minta server mengecek ulang ke Midtrans
      // (bukan menandai 'dibayar' dari aplikasi).
      if (pesananObj.status.toLowerCase() == 'menunggu_pembayaran') {
        try {
          await LayananApi.cekStatusPembayaran(pesananObj.nomorPesanan);
          final responUlang =
              await LayananApi.ambilRincianPesanan(widget.pesananId);
          if (responUlang.berhasil && responUlang.data != null) {
            pesananObj =
                Pesanan.fromJson(responUlang.data as Map<String, dynamic>);
          }
        } catch (_) {}
      }

      _tampilan.perbarui(() {
        _pesanan = pesananObj;
        _keadaan = KeadaanMuat.berhasil;
      });
    } else {
      _tampilan.perbarui(() {
        _keadaan = KeadaanMuat.galat;
        _pesanGalat = respon.message;
      });
    }
  }

  String get _namaDepan {
    final nama = StatePengguna.namaUserNotifier.value.trim();
    if (nama.isEmpty || nama == 'Tamu') return 'Klien';
    return nama.split(' ').first;
  }

  String get _labelStatus {
    switch ((_pesanan?.status ?? '').toLowerCase()) {
      case 'dibayar':
      case 'diproses':
      case 'dikirim':
      case 'selesai':
        return 'LUNAS';
      case 'dibatalkan':
        return 'DIBATALKAN';
      default:
        return 'TERKONFIRMASI';
    }
  }

  String get _estimasiKedatangan {
    final dibuat = _pesanan?.createdAt;
    if (dibuat == null) return '± 3 hari kerja';
    try {
      final tanggal = DateTime.parse(dibuat).add(const Duration(days: 3));
      return DateFormat('d MMMM y, HH:mm', 'id_ID').format(tanggal);
    } catch (_) {
      return '± 3 hari kerja';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Pembayaran berhasil',
            onKembali: () => NavigasiUniversal.keBeranda(context),
          ),
          body: _keadaan == KeadaanMuat.berhasil
              ? _bangunDenganPeta()
              : _bangunKonten(),
          bottomPanel: _keadaan == KeadaanMuat.berhasil ? _bangunPanelBawah() : null,
        );
      },
    );
  }

  double get _tinggiPeta =>
      (MediaQuery.of(context).size.height * 0.38).clamp(200.0, 340.0);

  /// Lookup koordinat kota dari teks alamat — sama seperti lacak pengiriman.
  ({double lat, double lng}) _koordinatTujuan() {
    final lower = (_pesanan?.alamat ?? '').toLowerCase();
    const peta = <String, ({double lat, double lng})>{
      'malang': (lat: -7.9666, lng: 112.6326),
      'surabaya': (lat: -7.2575, lng: 112.7521),
      'semarang': (lat: -6.9667, lng: 110.4167),
      'yogyakarta': (lat: -7.7956, lng: 110.3695),
      'jogja': (lat: -7.7956, lng: 110.3695),
      'bandung': (lat: -6.9175, lng: 107.6191),
      'jakarta': (lat: -6.2088, lng: 106.8456),
      'bekasi': (lat: -6.2383, lng: 106.9756),
      'tangerang': (lat: -6.1783, lng: 106.6319),
      'depok': (lat: -6.4025, lng: 106.7942),
      'bogor': (lat: -6.5971, lng: 106.8060),
      'medan': (lat: 3.5952, lng: 98.6722),
      'makassar': (lat: -5.1477, lng: 119.4327),
      'denpasar': (lat: -8.6705, lng: 115.2126),
      'bali': (lat: -8.6705, lng: 115.2126),
      'palembang': (lat: -2.9761, lng: 104.7754),
    };
    for (final e in peta.entries) {
      if (lower.contains(e.key)) return e.value;
    }
    return (lat: -6.2088, lng: 106.8456);
  }

  /// Peta tujuan di belakang konten — konten scroll menindihinya
  /// sehingga peta tidak terpotong di tepi viewport.
  Widget _bangunDenganPeta() {
    final koor = _koordinatTujuan();
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _tinggiPeta,
          child: Stack(
            children: [
              Positioned.fill(
                child: PetaLeafletWidget(
                  latitudeAwal: koor.lat,
                  longitudeAwal: koor.lng,
                  tinggi: _tinggiPeta,
                  onLokasiDipilih: (_, _) {},
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 90,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.background.withValues(alpha: 0),
                          AppColors.background,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _bangunKonten(),
      ],
    );
  }

  Widget _bangunKonten() {
    final masuk = _animasiMasuk;
    switch (_keadaan) {
      case KeadaanMuat.memuat:
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          children: [
            const SizedBox(height: AppSpace.s32),
            AppSkeleton.kotak(
              height: 80,
              width: 80,
              radius: AppRadius.pillAll,
            ),
            const SizedBox(height: AppSpace.s24),
            AppSkeleton.kotak(height: 26, width: 220, radius: AppRadius.pillAll),
            const SizedBox(height: AppSpace.s12),
            AppSkeleton.kotak(height: 16, width: 260, radius: AppRadius.pillAll),
          ],
        );
      case KeadaanMuat.galat:
        return AppErrorState(
          pesan: _pesanGalat.isNotEmpty
              ? _pesanGalat
              : 'Gagal memuat pesanan.',
          onCobaLagi: _muatPesanan,
        );
      case KeadaanMuat.kosong:
      case KeadaanMuat.berhasil:
        return ListView(
          padding: EdgeInsets.only(
            top: _keadaan == KeadaanMuat.berhasil
                ? _tinggiPeta - 40
                : AppSpace.s24,
            left: AppSpace.layar,
            right: AppSpace.layar,
            bottom: AppSpace.s24,
          ),
          children: [
            if (_keadaan != KeadaanMuat.berhasil)
              const SizedBox(height: AppSpace.s24),
            // Ikon sukses
            FadeSlideIn(
              aktif: masuk,
              dari: const Offset(0, 24),
              child: Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 40,
                    color: AppColors.success,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s24),
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul,
              dari: const Offset(0, 16),
              child: Column(
                children: [
                  Text(
                    'Konfirmasi pembayaran',
                    textAlign: TextAlign.center,
                    style: AppText.label,
                  ),
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    'Terima kasih, $_namaDepan',
                    textAlign: TextAlign.center,
                    style: AppText.h1.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Text(
                    'Pesanan eksklusif Anda telah terkonfirmasi dan sedang disiapkan oleh atelier.',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s24),

            // Nomor pesanan
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul * 2,
              dari: const Offset(0, 16),
              child: Container(
                padding: const EdgeInsets.only(bottom: AppSpace.s12),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.divider),
                  ),
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s4,
                  children: [
                    Text('PESANAN', style: AppText.label),
                    Text(
                      '#${_pesanan?.nomorPesanan ?? '-'}',
                      style: AppText.title.copyWith(fontSize: 13),
                    ),
                    const Text('·', style: TextStyle(color: AppColors.onSurfaceMuted)),
                    Text(_labelStatus, style: AppText.label.copyWith(color: AppColors.success)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s20),

            // Rincian
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul * 3,
              dari: const Offset(0, 20),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpace.s8,
                ),
                child: Column(
                  children: [
                    _barisRincian(
                      'Total pembayaran',
                      formatRupiah(_pesanan?.total ?? 0),
                      besar: true,
                    ),
                    _barisRincian(
                      'Metode',
                      _pesanan?.metodePembayaran ?? '-',
                    ),
                    _barisRincian(
                      'Estimasi kedatangan',
                      _estimasiKedatangan,
                    ),
                    _barisRincian(
                      'Tujuan',
                      _pesanan?.alamat ?? '-',
                      rataKanan: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s40),

            // Footer brand
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul * 4,
              dari: const Offset(0, 12),
              child: const Column(
                children: [
                  Text('ME', style: TextStyle(fontSize: 18, letterSpacing: 4, color: AppColors.onSurface)),
                  SizedBox(height: AppSpace.s4),
                  Text(
                    'HAUTE COUTURE & MODERN TAILORING',
                    style: TextStyle(fontSize: 10, letterSpacing: 2.5, color: AppColors.onSurfaceMuted),
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }

  Widget _barisRincian(
    String label,
    String nilai, {
    bool besar = false,
    bool rataKanan = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: AppText.label),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Text(
              nilai,
              textAlign: rataKanan ? TextAlign.right : TextAlign.left,
              maxLines: rataKanan ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: besar
                  ? AppText.priceSmall.copyWith(fontSize: 17)
                  : AppText.body.copyWith(color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bangunPanelBawah() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrimaryPillButton(
          label: 'Lihat detail pesanan',
          ikonAkhir: Icons.arrow_forward_rounded,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    HalamanRincianPesanan(pesananId: widget.pesananId),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpace.s8),
        SecondaryPillButton(
          label: 'Kembali ke beranda',
          onPressed: () => NavigasiUniversal.keBeranda(context),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }
}
