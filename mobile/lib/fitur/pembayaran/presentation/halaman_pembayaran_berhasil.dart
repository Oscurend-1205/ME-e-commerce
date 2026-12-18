import 'package:material_ui/material_ui.dart';

import '../../../enums.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/peta_leaflet_widget.dart';
import '../../../widgets/soft_card.dart';
import '../../rincian_pesanan/presentation/halaman_rincian_pesanan.dart';
import '../data/pembayaran_repository_impl.dart';
import '../domain/aturan_pembayaran_berhasil.dart';
import '../domain/pembayaran_repository.dart';
import '../domain/usecases/muat_pesanan_berhasil.dart';
import 'pembayaran_berhasil_controller.dart';

/// Pembayaran berhasil (design_mobile.md): header Navigasi, ikon sukses
/// circular, ucapan terima kasih, nomor pesanan, rincian, CTA detail.
class HalamanPembayaranBerhasil extends StatefulWidget {
  final int pesananId;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final PembayaranRepository repositori;

  const HalamanPembayaranBerhasil({
    super.key,
    required this.pesananId,
    this.repositori = const PembayaranRepositoryImpl(),
  });

  @override
  State<HalamanPembayaranBerhasil> createState() =>
      _HalamanPembayaranBerhasilState();
}

class _HalamanPembayaranBerhasilState extends State<HalamanPembayaranBerhasil> {
  late final PembayaranBerhasilController _c = PembayaranBerhasilController(
    pesananId: widget.pesananId,
    muat: MuatPesananBerhasil(widget.repositori),
    namaPengguna: () => StatePengguna.namaUserNotifier.value,
    segarkanKeranjangDanKatalog: () {
      StatePengguna.sinkronkanKeranjang();
      StatePengguna.triggerRefreshKatalog();
    },
  );

  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _c.mulai();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Pembayaran berhasil',
            onKembali: () => NavigasiUniversal.keBeranda(context),
          ),
          body: _c.keadaan == KeadaanMuat.berhasil
              ? _bangunDenganPeta()
              : _bangunKonten(),
          bottomPanel: _c.keadaan == KeadaanMuat.berhasil
              ? _bangunPanelBawah()
              : null,
        );
      },
    );
  }

  double get _tinggiPeta =>
      (MediaQuery.of(context).size.height * 0.38).clamp(200.0, 340.0);

  /// Peta tujuan di belakang konten — konten scroll menindihinya
  /// sehingga peta tidak terpotong di tepi viewport.
  Widget _bangunDenganPeta() {
    final koor = AturanPembayaranBerhasil.koordinatTujuan(_c.pesanan?.alamat);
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
    switch (_c.keadaan) {
      case KeadaanMuat.memuat:
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          children: [
            const SizedBox(height: AppSpace.s32),
            AppSkeleton.kotak(height: 80, width: 80, radius: AppRadius.pillAll),
            const SizedBox(height: AppSpace.s24),
            AppSkeleton.kotak(
              height: 26,
              width: 220,
              radius: AppRadius.pillAll,
            ),
            const SizedBox(height: AppSpace.s12),
            AppSkeleton.kotak(
              height: 16,
              width: 260,
              radius: AppRadius.pillAll,
            ),
          ],
        );
      case KeadaanMuat.galat:
        return AppErrorState(
          pesan: _c.pesanGalat.isNotEmpty
              ? _c.pesanGalat
              : 'Gagal memuat pesanan.',
          onCobaLagi: _c.muatPesanan,
        );
      case KeadaanMuat.kosong:
      case KeadaanMuat.berhasil:
        return ListView(
          padding: EdgeInsets.only(
            top: _c.keadaan == KeadaanMuat.berhasil
                ? _tinggiPeta - 40
                : AppSpace.s24,
            left: AppSpace.layar,
            right: AppSpace.layar,
            bottom: AppSpace.s24,
          ),
          children: [
            if (_c.keadaan != KeadaanMuat.berhasil)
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
                    'Terima kasih, ${_c.namaDepan}',
                    textAlign: TextAlign.center,
                    style: AppText.h1.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Text(
                    'Pesanan eksklusif Anda telah terkonfirmasi dan sedang disiapkan oleh atelier.',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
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
                  border: Border(bottom: BorderSide(color: AppColors.divider)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s4,
                  children: [
                    Text('PESANAN', style: AppText.label),
                    Text(
                      '#${_c.pesanan?.nomorPesanan ?? '-'}',
                      style: AppText.title.copyWith(fontSize: 13),
                    ),
                    const Text(
                      '·',
                      style: TextStyle(color: AppColors.onSurfaceMuted),
                    ),
                    Text(
                      _c.labelStatus,
                      style: AppText.label.copyWith(color: AppColors.success),
                    ),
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
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                child: Column(
                  children: [
                    _barisRincian(
                      'Total pembayaran',
                      formatRupiah(_c.pesanan?.total ?? 0),
                      besar: true,
                    ),
                    _barisRincian(
                      'Metode',
                      _c.pesanan?.metodePembayaran ?? '-',
                    ),
                    _barisRincian('Estimasi kedatangan', _c.estimasiKedatangan),
                    _barisRincian(
                      'Tujuan',
                      _c.pesanan?.alamat ?? '-',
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
                  Text(
                    'ME',
                    style: TextStyle(
                      fontSize: 18,
                      letterSpacing: 4,
                      color: AppColors.onSurface,
                    ),
                  ),
                  SizedBox(height: AppSpace.s4),
                  Text(
                    'HAUTE COUTURE & MODERN TAILORING',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 2.5,
                      color: AppColors.onSurfaceMuted,
                    ),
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
          SizedBox(width: 110, child: Text(label, style: AppText.label)),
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
    _c.dispose();
    super.dispose();
  }
}
