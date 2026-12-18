import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../models/pesanan.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../services/layanan_fcm.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/soft_card.dart';
import '../../../widgets/peta_rute_pengiriman_widget.dart';
import '../../rincian_pesanan/presentation/halaman_rincian_pesanan.dart';
import '../data/lacak_pengiriman_repository_impl.dart';
import '../domain/aturan_lacak_pengiriman.dart';
import '../domain/lacak_pengiriman_repository.dart';
import '../domain/usecases/muat_ulang_pesanan.dart';
import 'lacak_pengiriman_controller.dart';

/// Lacak pengiriman (design_mobile.md): header Navigasi, peta rute,
/// kartu estimasi + stepper progres, info kurir/resi, timeline log.
class HalamanLacakPengiriman extends StatefulWidget {
  final Pesanan pesanan;

  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final LacakPengirimanRepository repositori;

  const HalamanLacakPengiriman({
    super.key,
    required this.pesanan,
    this.repositori = const LacakPengirimanRepositoryImpl(),
  });

  @override
  State<HalamanLacakPengiriman> createState() => _HalamanLacakPengirimanState();
}

class _HalamanLacakPengirimanState extends State<HalamanLacakPengiriman> {
  final PengendaliPetaRute _pengendaliPeta = PengendaliPetaRute();
  late final LacakPengirimanController _c = LacakPengirimanController(
    pesananAwal: widget.pesanan,
    muat: MuatUlangPesanan(widget.repositori),
    sinyal: LayananFcm.sinyalPesanan,
  );

  @override
  void initState() {
    super.initState();
    _c.mulai();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final pesananAktif = _c.pesananAktif;
        final tujuan = AturanLacakPengiriman.deteksiKoordinatTujuan(
          pesananAktif.alamat,
        );
        final rute = pesananAktif.rutePemberhentian;
        final latAsal = rute.isNotEmpty ? rute.first.lat : -6.9175;
        final lngAsal = rute.isNotEmpty ? rute.first.lng : 107.6191;
        final latTujuan = rute.isNotEmpty ? rute.last.lat : tujuan.lat;
        final lngTujuan = rute.isNotEmpty ? rute.last.lng : tujuan.lng;
        final timeline = AturanLacakPengiriman.bangunTimeline(
          pesananAktif,
          tujuan.kota,
        );
        final estimasi = AturanLacakPengiriman.estimasiTiba(
          pesananAktif,
          DateTime.now(),
        );
        final resi = pesananAktif.nomorResi ?? pesananAktif.nomorPesanan;
        final fotoProdukPertama = AturanLacakPengiriman.fotoProdukPertama(
          pesananAktif,
          Konstan.storageUrl,
        );

        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          header: HeaderNavigasi(
            judul: AturanLacakPengiriman.judulAppBar(pesananAktif),
            onKembali: () => Navigator.pop(context),
            aksiKanan: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleIconButton(
                  ikon: _c.sedangMuatUlang
                      ? Icons.hourglass_empty_rounded
                      : Icons.refresh_rounded,
                  tooltip: 'Perbarui posisi kurir',
                  onTap: _c.sedangMuatUlang ? null : () => _c.muatUlang(),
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
                    'peta_${pesananAktif.id}_${pesananAktif.indeksPemberhentian}_${rute.length}',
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
                      : '${pesananAktif.namaPenerima} (${tujuan.kota})',
                  labelTruk: AturanLacakPengiriman.labelTooltipTruk(
                    pesananAktif,
                  ),
                  progres: AturanLacakPengiriman.progresRute(pesananAktif),
                  titikPemberhentian: rute,
                  indeksAktif: pesananAktif.indeksPemberhentian,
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
                          onRefresh: () => _c.muatUlang(),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pesananAktif.status == 'selesai'
                                            ? estimasi
                                            : 'Estimasi tiba: $estimasi',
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: AppRadius.thumbAll,
                                            child: SizedBox(
                                              width: 44,
                                              height: 44,
                                              child:
                                                  fotoProdukPertama != null &&
                                                      fotoProdukPertama
                                                          .isNotEmpty
                                                  ? FotoDummy.bangunGambar(
                                                      url: fotoProdukPertama,
                                                      fit: BoxFit.cover,
                                                    )
                                                  : Container(
                                                      color: AppColors
                                                          .surfaceMuted,
                                                      child: const Icon(
                                                        Icons
                                                            .checkroom_outlined,
                                                        color: AppColors
                                                            .onSurfaceMuted,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                          const SizedBox(width: AppSpace.s12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  pesananAktif.namaKurir ??
                                                      'Kurir Toko ME',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppText.title,
                                                ),
                                                GestureDetector(
                                                  onTap: () {
                                                    Clipboard.setData(
                                                      ClipboardData(text: resi),
                                                    );
                                                    AppToast.tampilkan(
                                                      context,
                                                      pesan:
                                                          'Resi $resi disalin.',
                                                      ikon: Icons.copy_rounded,
                                                    );
                                                  },
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: AppSpace.s2,
                                                        ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Flexible(
                                                          child: Text(
                                                            resi,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                AppText.caption,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: AppSpace.s4,
                                                        ),
                                                        const Icon(
                                                          Icons.copy_rounded,
                                                          size: 13,
                                                          color: AppColors
                                                              .onSurfaceMuted,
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
                                                  builder: (_) =>
                                                      HalamanRincianPesanan(
                                                        pesananId:
                                                            pesananAktif.id,
                                                      ),
                                                ),
                                              );
                                            },
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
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
                                        final terakhir =
                                            i == timeline.length - 1;
                                        return IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              SizedBox(
                                                width: 76,
                                                child: Text(
                                                  item.waktu,
                                                  style: AppText.label.copyWith(
                                                    fontSize: 11,
                                                    color: item.aktif
                                                        ? AppColors.success
                                                        : AppColors
                                                              .onSurfaceMuted,
                                                  ),
                                                ),
                                              ),
                                              Column(
                                                children: [
                                                  Container(
                                                    width: 10,
                                                    height: 10,
                                                    margin:
                                                        const EdgeInsets.only(
                                                          top: 3,
                                                        ),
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
                                                        color:
                                                            AppColors.divider,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(
                                                width: AppSpace.s12,
                                              ),
                                              Expanded(
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: AppSpace.s16,
                                                      ),
                                                  child: Text(
                                                    item.keterangan,
                                                    style: AppText.body.copyWith(
                                                      fontSize: 13,
                                                      height: 1.4,
                                                      color: item.aktif
                                                          ? AppColors.success
                                                          : AppColors
                                                                .onSurfaceMuted,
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
    final tahap = AturanLacakPengiriman.tahapAktif(_c.pesananAktif);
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
