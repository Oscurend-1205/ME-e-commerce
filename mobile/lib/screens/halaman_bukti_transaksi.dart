import 'package:material_ui/material_ui.dart';

import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../motion/page_transitions.dart';
import '../services/state_pengguna.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_states.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import 'halaman_login.dart';

/// Bukti transaksi (design_mobile.md): kartu status verifikasi + daftar
/// dokumen terkait + CTA unduh.
class HalamanBuktiTransaksi extends StatelessWidget {
  const HalamanBuktiTransaksi({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: StatePengguna.isLoggedInNotifier,
      builder: (context, isLoggedIn, _) {
        if (!isLoggedIn) {
          return AppScaffold(
            header: HeaderNavigasi(
              judul: 'Bukti transaksi',
              onKembali: () => Navigator.maybePop(context),
            ),
            body: AppEmptyState(
              ikon: Icons.lock_outline_rounded,
              judul: 'Masuk diperlukan',
              pesan: 'Silakan masuk untuk melihat bukti transaksi Anda.',
              labelAksi: 'Masuk sekarang',
              onAksi: () => Navigator.push(
                context,
                fadeThroughRoute(const HalamanLogin()),
              ),
            ),
          );
        }

        return _bangunKonten(context);
      },
    );
  }

  Widget _bangunKonten(BuildContext context) {
    final daftarBukti = [
      _BuktiItem(
        judul: 'Invoice Pembelian',
        deskripsi: 'ME Atelier · INV-2026-1048',
        subtitle: 'PDF · 1.2 MB',
        ikon: Icons.receipt_long_outlined,
      ),
      _BuktiItem(
        judul: 'Bukti Pembayaran',
        deskripsi: 'Transfer VA BCA · 12 Nov 2026',
        subtitle: 'JPG · 840 KB',
        ikon: Icons.image_outlined,
      ),
      _BuktiItem(
        judul: 'E-Tiket Pengiriman',
        deskripsi: 'ME White Glove · AWB 88240177',
        subtitle: 'PDF · 540 KB',
        ikon: Icons.local_shipping_outlined,
      ),
    ];

    return AppScaffold(
      header: HeaderNavigasi(
        judul: 'Bukti transaksi',
        onKembali: () => Navigator.maybePop(context),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          FadeSlideIn(
            dari: const Offset(0, 20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.success,
                          size: 20,
                        ),
                        SizedBox(width: AppSpace.s8),
                        Text(
                          'Pembayaran telah diverifikasi',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s16),
                    const Text(
                      'INV-2026-1048',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      'ME Atelier · Pesanan No. 1048',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: AppSpace.s16),
                    _barisInfo('Nominal', 'Rp 2.498.000'),
                    _barisInfo('Tanggal', '12 Nov 2026'),
                    _barisInfo('Metode', 'Virtual Account BCA'),
                    _barisInfo('Status', 'Lunas'),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
            child: FadeSlideIn(
              delay: MotionDur.staggerJudul,
              dari: const Offset(0, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dokumen terkait', style: AppText.title),
                  const SizedBox(height: AppSpace.s12),
                  ...daftarBukti.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s12),
                      child: _kartuDokumen(item),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomPanel: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        child: PrimaryPillButton(
          label: 'Unduh semua dokumen',
          ikonAkhir: Icons.download_rounded,
          onPressed: () {},
        ),
      ),
    );
  }

  Widget _kartuDokumen(_BuktiItem item) {
    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s14),
      onTap: () {},
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.ikon, color: AppColors.onSurface, size: 20),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.judul,
                  style: AppText.title.copyWith(fontSize: 14),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(item.deskripsi, style: AppText.caption),
                const SizedBox(height: AppSpace.s2),
                Text(
                  item.subtitle,
                  style: AppText.label.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.onSurfaceMuted,
          ),
        ],
      ),
    );
  }

  static Widget _barisInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppText.caption),
          Text(
            value,
            style: AppText.body.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BuktiItem {
  final String judul;
  final String deskripsi;
  final String subtitle;
  final IconData ikon;

  const _BuktiItem({
    required this.judul,
    required this.deskripsi,
    required this.subtitle,
    required this.ikon,
  });
}
