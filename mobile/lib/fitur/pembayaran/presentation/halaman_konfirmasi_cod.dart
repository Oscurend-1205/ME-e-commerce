import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../enums.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../riwayat_pesanan/presentation/halaman_riwayat_pesanan.dart';
import '../data/pembayaran_repository_impl.dart';
import '../domain/pembayaran_repository.dart';
import '../domain/usecases/muat_pesanan_cod.dart';
import 'konfirmasi_cod_controller.dart';

/// Konfirmasi pesanan COD (design_mobile.md): header Navigasi, banner
/// konfirmasi, rincian tagihan tunai, panduan pembayaran, tujuan kirim,
/// panel aksi bawah.
class HalamanKonfirmasiCod extends StatefulWidget {
  final int pesananId;
  final Map<String, dynamic>? dataPesananAwal;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final PembayaranRepository repositori;

  const HalamanKonfirmasiCod({
    super.key,
    required this.pesananId,
    this.dataPesananAwal,
    this.repositori = const PembayaranRepositoryImpl(),
  });

  @override
  State<HalamanKonfirmasiCod> createState() => _HalamanKonfirmasiCodState();
}

class _HalamanKonfirmasiCodState extends State<HalamanKonfirmasiCod> {
  late final KonfirmasiCodController _c = KonfirmasiCodController(
    pesananId: widget.pesananId,
    dataPesananAwal: widget.dataPesananAwal,
    muat: MuatPesananCod(widget.repositori),
  );

  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _c.muat();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _salinNomorPesanan(String nomor) {
    Clipboard.setData(ClipboardData(text: nomor));
    AppToast.tampilkan(
      context,
      pesan: 'Nomor pesanan disalin.',
      ikon: Icons.copy_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Pesanan COD',
            onKembali: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
          body: switch (_c.keadaan) {
            KeadaanMuat.memuat => ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              children: [
                AppSkeleton(
                  child: Container(
                    height: 180,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.cardAll,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                AppSkeleton(
                  child: Container(
                    height: 160,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.cardAll,
                    ),
                  ),
                ),
              ],
            ),
            KeadaanMuat.kosong => AppEmptyState(
              ikon: Icons.receipt_long_outlined,
              judul: 'Pesanan tidak ditemukan',
              labelAksi: 'Kembali',
              onAksi: () => Navigator.pop(context),
            ),
            KeadaanMuat.galat => AppErrorState(
              pesan: _c.pesanGalat.isNotEmpty
                  ? _c.pesanGalat
                  : 'Gagal memuat pesanan.',
              onCobaLagi: _c.muat,
            ),
            KeadaanMuat.berhasil => _bangunKontenUtama(),
          },
          bottomPanel: _c.keadaan == KeadaanMuat.berhasil
              ? _bangunPanelBawah()
              : null,
        );
      },
    );
  }

  Widget _bangunKontenUtama() {
    final p = _c.pesanan!;
    final masuk = _animasiMasuk;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Banner konfirmasi
        FadeSlideIn(
          aktif: masuk,
          dari: const Offset(0, 20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
            child: SoftCard(
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppColors.onPrimary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s16),
                  Text(
                    'Pesanan COD diterima',
                    textAlign: TextAlign.center,
                    style: AppText.h2.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    'Pesanan Anda menggunakan Tunai di Tempat dan sedang menunggu verifikasi atelier.',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s16),
                  GestureDetector(
                    onTap: () => _salinNomorPesanan(p.nomorPesanan),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s16,
                        vertical: AppSpace.s8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'No. #${p.nomorPesanan}',
                              style: AppText.title.copyWith(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpace.s8),
                          const Icon(
                            Icons.copy_rounded,
                            size: 14,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),

        // Rincian tagihan
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul,
          dari: const Offset(0, 20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
            child: SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 18,
                        color: AppColors.onSurface,
                      ),
                      const SizedBox(width: AppSpace.s8),
                      Text('Tagihan tunai (COD)', style: AppText.title),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s16),
                  _barisRincian('Subtotal produk', formatRupiah(p.subtotal)),
                  if (p.diskon > 0) ...[
                    const SizedBox(height: AppSpace.s8),
                    _barisRincian(
                      'Diskon ${p.kodePromo ?? ''}'.trim(),
                      '-${formatRupiah(p.diskon)}',
                    ),
                  ],
                  const SizedBox(height: AppSpace.s8),
                  _barisRincian(
                    'Ongkos kirim (${p.namaKurir ?? "Kurir"})',
                    formatRupiah(p.ongkir),
                  ),
                  const SizedBox(height: AppSpace.s8),
                  _barisRincian(
                    'Biaya penanganan',
                    formatRupiah(p.biayaPenanganan),
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Container(
                    padding: const EdgeInsets.all(AppSpace.s12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.cardAll,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Total dibayar ke kurir',
                            style: AppText.label.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              formatRupiah(p.total),
                              style: AppText.price,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),

        // Panduan pembayaran tunai
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul * 2,
          dari: const Offset(0, 20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
            child: SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 18,
                        color: AppColors.onSurface,
                      ),
                      const SizedBox(width: AppSpace.s8),
                      Text('Pembayaran saat barang tiba', style: AppText.title),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s16),
                  _instruksi(
                    '1',
                    'Siapkan uang tunai pas ${formatRupiah(p.total)}.',
                  ),
                  const SizedBox(height: AppSpace.s12),
                  _instruksi(
                    '2',
                    'Pastikan nomor telepon aktif — kurir akan menghubungi Anda.',
                  ),
                  const SizedBox(height: AppSpace.s12),
                  _instruksi(
                    '3',
                    'Periksa keutuhan paket dan label resi sebelum serah terima.',
                  ),
                  const SizedBox(height: AppSpace.s12),
                  _instruksi('4', 'Simpan bukti tanda terima dari kurir.'),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),

        // Tujuan pengiriman
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul * 3,
          dari: const Offset(0, 20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
            child: SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: AppColors.onSurface,
                      ),
                      const SizedBox(width: AppSpace.s8),
                      Text('Tujuan pengiriman', style: AppText.title),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Text(
                    p.namaPenerima.isNotEmpty ? p.namaPenerima : 'Penerima',
                    style: AppText.title,
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    p.alamat.isNotEmpty ? p.alamat : '-',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _barisRincian(String label, String nilai) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppText.caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        Text(
          nilai,
          style: AppText.body.copyWith(
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _instruksi(String nomor, String teks) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Text(
            nomor,
            style: AppText.label.copyWith(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        Expanded(
          child: Text(
            teks,
            style: AppText.body.copyWith(
              color: AppColors.onSurfaceMuted,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _bangunPanelBawah() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SecondaryPillButton(
          label: 'Kembali ke beranda',
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
        ),
        const SizedBox(height: AppSpace.s8),
        PrimaryPillButton(
          label: 'Lihat riwayat pesanan',
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const HalamanRiwayatPesanan(),
              ),
            );
          },
        ),
      ],
    );
  }
}
