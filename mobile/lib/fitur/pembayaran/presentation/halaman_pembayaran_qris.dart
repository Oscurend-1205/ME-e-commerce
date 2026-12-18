import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../constants.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../rincian_pesanan/presentation/halaman_rincian_pesanan.dart';
import '../data/pembayaran_repository_impl.dart';
import '../domain/aturan_qris.dart';
import '../domain/pembayaran_repository.dart';
import '../domain/usecases/cek_status_pembayaran.dart';
import '../domain/usecases/simulasi_bayar.dart';
import 'pembayaran_qris_controller.dart';

/// Pembayaran QRIS (design_mobile.md): header Navigasi, banner countdown,
/// kartu detail transaksi, QR resmi Midtrans, panduan, CTA "Saya sudah bayar".
class HalamanPembayaranQris extends StatefulWidget {
  final int pesananId;
  final String nomorPesanan;
  final int total;
  final String? qrUrl;
  final String? qrString;
  final String? expiredAt;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final PembayaranRepository repositori;

  const HalamanPembayaranQris({
    super.key,
    required this.pesananId,
    required this.nomorPesanan,
    required this.total,
    this.qrUrl,
    this.qrString,
    this.expiredAt,
    this.repositori = const PembayaranRepositoryImpl(),
  });

  @override
  State<HalamanPembayaranQris> createState() => _HalamanPembayaranQrisState();
}

class _HalamanPembayaranQrisState extends State<HalamanPembayaranQris> {
  late final PembayaranQrisController _c = PembayaranQrisController(
    pesananId: widget.pesananId,
    nomorPesanan: widget.nomorPesanan,
    expiredAt: widget.expiredAt,
    cekStatus: CekStatusPembayaran(widget.repositori),
    simulasi: SimulasiBayar(widget.repositori),
    saatPembayaranDiterima: _saatPembayaranDiterima,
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

  void _saatPembayaranDiterima() {
    AppToast.tampilkan(
      context,
      pesan: 'Pembayaran QRIS berhasil diterima!',
      ikon: Icons.check_circle_rounded,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            HalamanRincianPesanan(pesananId: widget.pesananId),
      ),
    );
  }

  void _sayaSudahBayar() async {
    final tampilkanDialog = await _c.sayaSudahBayar();

    if (!mounted) return;

    if (!tampilkanDialog) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.panelAll),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Konfirmasi pembayaran QRIS',
                style: AppText.h2.copyWith(fontSize: 17),
              ),
              const SizedBox(height: AppSpace.s12),
              Text(
                'Sistem sedang memverifikasi transfer QRIS Anda secara otomatis ke Midtrans. Jika Anda baru saja menyelesaikan transaksi, status akan segera berubah.',
                style: AppText.body.copyWith(height: 1.5),
              ),
              const SizedBox(height: AppSpace.s24),
              SecondaryPillButton(
                label: 'Tutup',
                onPressed: () => Navigator.pop(ctx),
              ),
              const SizedBox(height: AppSpace.s8),
              if (kDebugMode || Konstan.modeUts)
                SecondaryPillButton(
                  label: 'Simulasi bayar (dev)',
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _c.simulasiBayar();
                  },
                ),
              if (kDebugMode || Konstan.modeUts)
                const SizedBox(height: AppSpace.s8),
              PrimaryPillButton(
                label: 'Refresh status',
                onPressed: () {
                  Navigator.pop(ctx);
                  _c.cekStatusPembayaran();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Pembayaran QRIS',
            onKembali: () => Navigator.pop(context),
          ),
          body: _bangunKonten(),
          bottomPanel: _bangunPanelBawah(),
        );
      },
    );
  }

  Widget _bangunKonten() {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Banner countdown
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: SoftCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s16,
              vertical: AppSpace.s12,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 18,
                      color: AppColors.onSurface,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Text(
                      'Batas waktu pembayaran',
                      style: AppText.title.copyWith(fontSize: 13),
                    ),
                  ],
                ),
                Text(
                  _c.waktuSisa,
                  style: AppText.priceSmall.copyWith(
                    fontSize: 17,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),

        // Detail transaksi
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Detail transaksi', style: AppText.title),
                const SizedBox(height: AppSpace.s12),
                _barisInfo('Nomor pesanan', widget.nomorPesanan),
                const SizedBox(height: AppSpace.s8),
                _barisInfo('Total pembayaran', formatRupiah(widget.total)),
                const SizedBox(height: AppSpace.s12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Status pesanan', style: AppText.caption),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s8,
                        vertical: AppSpace.s4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (_c.pembayaranDiterima
                                    ? AppColors.success
                                    : AppColors.warning)
                                .withValues(alpha: 0.1),
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        _c.pembayaranDiterima
                            ? 'DIBAYAR'
                            : 'MENUNGGU PEMBAYARAN',
                        style: AppText.label.copyWith(
                          fontSize: 10,
                          color: _c.pembayaranDiterima
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),

        // QR Code
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: _bangunQrCode(),
        ),
        const SizedBox(height: AppSpace.s16),

        // Panduan
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Panduan pembayaran', style: AppText.title),
                const SizedBox(height: AppSpace.s16),
                _instruksiLangkah(
                  1,
                  'Buka aplikasi e-wallet atau mobile banking favorit Anda.',
                ),
                const SizedBox(height: AppSpace.s12),
                _instruksiLangkah(2, 'Pilih menu "Bayar" atau "Scan QRIS".'),
                const SizedBox(height: AppSpace.s12),
                _instruksiLangkah(3, 'Arahkan kamera ke QR Code di atas.'),
                const SizedBox(height: AppSpace.s12),
                _instruksiLangkah(
                  4,
                  'Pastikan nominal tepat ${formatRupiah(widget.total)}.',
                ),
                const SizedBox(height: AppSpace.s12),
                _instruksiLangkah(
                  5,
                  'Masukkan PIN. Halaman ini terverifikasi otomatis.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _barisInfo(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.caption),
        Flexible(
          child: Text(
            nilai,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.title.copyWith(fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _bangunQrCode() {
    final effectiveQrString = AturanQris.stringQrEfektif(
      qrString: widget.qrString,
      nomorPesanan: widget.nomorPesanan,
      total: widget.total,
    );

    final effectiveQrUrl = AturanQris.urlQrEfektif(
      qrUrl: widget.qrUrl,
      stringQr: effectiveQrString,
    );

    final isMidtransOfficial = AturanQris.qrResmiMidtrans(widget.qrUrl);

    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(
        children: [
          // Banner QRIS merah resmi
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s16,
              vertical: AppSpace.s12,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFE1251B), // Merah resmi QRIS Indonesia
              borderRadius: AppRadius.cardAll,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: const Text(
                        'QRIS',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          color: Color(0xFFE1251B),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    const Text(
                      'PEMBAYARAN DIGITAL',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: const Text(
                    'GPN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s16),

          // QR image
          Container(
            width: 250,
            height: 250,
            padding: const EdgeInsets.all(AppSpace.s8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: AppColors.divider),
            ),
            alignment: Alignment.center,
            child: isMidtransOfficial
                ? Image.network(
                    effectiveQrUrl,
                    width: 230,
                    height: 230,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const SizedBox(
                        height: 200,
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Image.network(
                        AturanQris.urlQrCadangan(widget.nomorPesanan),
                        fit: BoxFit.contain,
                      );
                    },
                  )
                : Image.network(
                    effectiveQrUrl,
                    width: 230,
                    height: 230,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const SizedBox(
                        height: 200,
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Image.network(
                        AturanQris.urlQrCadangan(widget.nomorPesanan),
                        fit: BoxFit.contain,
                      );
                    },
                  ),
          ),
          const SizedBox(height: AppSpace.s16),

          Text(
            formatRupiah(widget.total),
            style: AppText.priceSmall.copyWith(fontSize: 20),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            'Scan QRIS dengan GoPay, BCA, Mandiri, OVO, ShopeePay, atau m-Banking apa pun',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(height: 1.4),
          ),
          const SizedBox(height: AppSpace.s16),

          // Aksi salin
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              SecondaryPillButton(
                label: isMidtransOfficial ? 'Salin URL QR' : 'Salin kode QRIS',
                ikon: Icons.copy_rounded,
                onPressed: () {
                  final stringToCopy = isMidtransOfficial
                      ? effectiveQrUrl
                      : effectiveQrString;
                  Clipboard.setData(ClipboardData(text: stringToCopy));
                  AppToast.tampilkan(
                    context,
                    pesan: isMidtransOfficial
                        ? 'URL QR Code Midtrans disalin.'
                        : 'Kode string QRIS disalin.',
                    ikon: Icons.copy_rounded,
                  );
                },
              ),
              SecondaryPillButton(
                label: 'Simulator',
                ikon: Icons.open_in_new_rounded,
                onPressed: () {
                  Clipboard.setData(
                    const ClipboardData(text: AturanQris.urlSimulator),
                  );
                  AppToast.tampilkan(
                    context,
                    pesan: 'Link Midtrans QRIS Simulator disalin.',
                    ikon: Icons.copy_rounded,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _instruksiLangkah(int nomor, String teks) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
          alignment: Alignment.center,
          child: Text(
            '$nomor',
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
    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.hourglass_top_rounded,
                size: 18,
                color: AppColors.onSurfaceMuted,
              ),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: Text(
                  'Status diperiksa otomatis setiap 4 detik',
                  style: AppText.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s12),
          PrimaryPillButton(
            label: 'Saya sudah bayar',
            loading: _c.sedangMemproses,
            onPressed: _c.sedangMemproses ? null : _sayaSudahBayar,
          ),
        ],
      ),
    );
  }
}
