import 'package:material_ui/material_ui.dart';

import '../../../models/metode_pembayaran.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/pressable_scale.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../auth/presentation/halaman_login.dart';
import '../data/metode_pembayaran_repository_impl.dart';
import '../domain/metode_pembayaran_repository.dart';
import '../domain/usecases/muat_metode_pembayaran.dart';
import 'metode_pembayaran_controller.dart';

class HalamanMetodePembayaran extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final MetodePembayaranRepository repositori;

  const HalamanMetodePembayaran({
    super.key,
    this.repositori = const MetodePembayaranRepositoryImpl(),
  });

  @override
  State<HalamanMetodePembayaran> createState() => _HalamanMetodePembayaranState();
}

class _HalamanMetodePembayaranState extends State<HalamanMetodePembayaran> {
  late final MetodePembayaranController _c = MetodePembayaranController(
    muat: MuatMetodePembayaran(widget.repositori),
  );
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    if (StatePengguna.isLoggedInNotifier.value) {
      _c.muat();
    }
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _bukaLogin() async {
    final hasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
    );
    if (hasil == true && mounted) {
      await _c.muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final isLoggedIn = StatePengguna.isLoggedInNotifier.value;
        final metodeTerpilih = _c.terpilih;

        return ValueListenableBuilder<bool>(
          valueListenable: StatePengguna.isLoggedInNotifier,
          builder: (context, loggedIn, _) {
            return AppScaffold(
              header: HeaderNavigasi(
                judul: 'Metode pembayaran',
                onKembali: () => Navigator.maybePop(context),
              ),
              body: _bangunKonten(isLoggedIn, loggedIn),
              bottomPanel: loggedIn && metodeTerpilih != null
                  ? PrimaryPillButton(
                      label: 'Lanjutkan',
                      ikonAkhir: Icons.arrow_forward_rounded,
                      onPressed: () {
                        AppToast.tampilkan(
                          context,
                          pesan:
                              'Metode ${metodeTerpilih.nama} dipilih untuk checkout.',
                          ikon: Icons.check_circle_rounded,
                        );
                        Navigator.maybePop(context, metodeTerpilih);
                      },
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  Widget _bangunKonten(bool isLoggedIn, bool loggedIn) {
    final masuk = _animasiMasuk;

    if (!loggedIn) {
      return FadeSlideIn(
        aktif: masuk,
        dari: const Offset(0, 20),
        child: AppEmptyState(
          ikon: Icons.lock_outline_rounded,
          judul: 'Masuk diperlukan',
          pesan:
              'Masuk ke akun Anda untuk melihat metode pembayaran yang tersedia.',
          labelAksi: 'Masuk sekarang',
          onAksi: _bukaLogin,
        ),
      );
    }

    if (_c.sedangMemuat) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        children: [
          const SizedBox(height: AppSpace.s16),
          for (var i = 0; i < 3; i++) ...[
            AppSkeleton.kotak(height: 76, radius: AppRadius.cardAll),
            const SizedBox(height: AppSpace.s12),
          ],
        ],
      );
    }

    if (_c.pesanGalat != null) {
      return AppErrorState(
        pesan: _c.pesanGalat!,
        onCobaLagi: _c.muat,
      );
    }

    if (_c.daftar.isEmpty) {
      return AppEmptyState(
        ikon: Icons.account_balance_wallet_outlined,
        judul: 'Belum ada metode',
        pesan: 'Belum ada metode pembayaran tersedia saat ini.',
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      children: [
        FadeSlideIn(
          aktif: masuk,
          dari: const Offset(0, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pilih metode', style: AppText.h2.copyWith(fontSize: 24)),
              const SizedBox(height: AppSpace.s8),
              Text(
                'Metode pembayaran yang tersedia untuk akunmu.',
                style: AppText.body,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s20),
        ..._c.daftar.asMap().entries.map((entry) {
          final index = entry.key;
          final metode = entry.value;
          final selected = _c.indeksDipilih == index;
          return FadeSlideIn(
            aktif: masuk,
            delay: MotionDur.staggerKartu * (index + 1),
            dari: const Offset(0, 20),
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s12),
              child: _bangunKartuMetode(metode, selected, index),
            ),
          );
        }),
        const SizedBox(height: AppSpace.s24),
        FadeSlideIn(
          aktif: masuk,
          dari: const Offset(0, 16),
          child: SoftCard(
            padding: const EdgeInsets.all(AppSpace.s14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 20,
                  color: AppColors.onSurface,
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Text(
                    'Pembayaran diproses aman melalui gateway tepercaya. Data kamu tidak disimpan di perangkat.',
                    style: AppText.caption.copyWith(height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s24),
      ],
    );
  }

  Widget _bangunKartuMetode(
    MetodePembayaran metode,
    bool selected,
    int index,
  ) {
    final adalahCod = metode.kode.toLowerCase().contains('cod') ||
        metode.kode.toLowerCase().contains('tunai');

    return PressableScale(
      jenis: JenisTekan.kartu,
      onTap: () => _c.pilih(index),
      semanticLabel: metode.nama,
      child: AnimatedContainer(
        duration: MotionDur.quick,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.cardAll,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.thumbAll,
                ),
                child: Icon(
                  adalahCod
                      ? Icons.payments_outlined
                      : Icons.credit_card_outlined,
                  size: 22,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(width: AppSpace.s14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(metode.nama, style: AppText.title),
                    if (metode.kode.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        adalahCod
                            ? 'Bayar tunai saat barang diterima'
                            : metode.kode.toUpperCase(),
                        style: AppText.caption,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 22,
                color: selected ? AppColors.primary : AppColors.onSurfaceMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
