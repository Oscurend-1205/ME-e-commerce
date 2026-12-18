import 'package:material_ui/material_ui.dart';

import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../auth/presentation/halaman_login.dart';
import '../data/me_pay_repository_impl.dart';
import '../domain/aturan_me_pay.dart';
import '../domain/me_pay_repository.dart';
import '../domain/sinyal_me_pay.dart';
import '../domain/transaksi_me_pay.dart';
import '../domain/usecases/cek_topup.dart';
import '../domain/usecases/muat_dompet.dart';
import '../domain/usecases/muat_riwayat.dart';
import 'halaman_bayar_topup_me_pay.dart';
import 'halaman_topup_me_pay.dart';
import 'me_pay_controller.dart';

/// Layar ME Pay: saldo, tombol top up, dan riwayat mutasi.
class HalamanMePay extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final MePayRepository repositori;

  const HalamanMePay({
    super.key,
    this.repositori = const MePayRepositoryImpl(),
  });

  @override
  State<HalamanMePay> createState() => _HalamanMePayState();
}

class _HalamanMePayState extends State<HalamanMePay> {
  late final MePayController _c = MePayController(
    muatDompet: MuatDompet(widget.repositori),
    muatRiwayat: MuatRiwayat(widget.repositori),
  );
  final ScrollController _gulir = ScrollController();

  @override
  void initState() {
    super.initState();
    if (StatePengguna.isLoggedInNotifier.value) _c.muat();
    SinyalMePay.saldoBerubah.addListener(_saatSaldoBerubah);
    _gulir.addListener(() {
      if (_gulir.position.pixels >= _gulir.position.maxScrollExtent - 200) {
        _c.muatLagi();
      }
    });
  }

  @override
  void dispose() {
    SinyalMePay.saldoBerubah.removeListener(_saatSaldoBerubah);
    _gulir.dispose();
    _c.dispose();
    super.dispose();
  }

  void _saatSaldoBerubah() {
    if (mounted && StatePengguna.isLoggedInNotifier.value) {
      _c.muat(senyap: true);
    }
  }

  Future<void> _bukaLogin() async {
    final hasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
    );
    if (hasil == true && mounted) await _c.muat();
  }

  Future<void> _topUp() async {
    final dompet = _c.dompet;
    if (dompet == null) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            HalamanTopUpMePay(dompet: dompet, repositori: widget.repositori),
      ),
    );
    if (mounted) await _c.muat(senyap: true);
  }

  Future<void> _bukaTagihan(TransaksiMePay t) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanBayarTopUpMePay(
          transaksi: t,
          cek: CekTopUp(widget.repositori),
        ),
      ),
    );
    if (mounted) await _c.muat(senyap: true);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: StatePengguna.isLoggedInNotifier,
      builder: (context, masuk, _) {
        return ListenableBuilder(
          listenable: _c,
          builder: (context, _) => AppScaffold(
            header: HeaderNavigasi(
              judul: 'ME Pay',
              onKembali: () => Navigator.maybePop(context),
            ),
            body: _bangunIsi(masuk),
            bottomPanel: masuk && _c.dompet != null
                ? PrimaryPillButton(
                    label: 'Top up saldo',
                    ikonAkhir: Icons.add_card_rounded,
                    onPressed: _topUp,
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _bangunIsi(bool masuk) {
    if (!masuk) {
      return AppEmptyState(
        ikon: Icons.lock_outline_rounded,
        judul: 'Masuk diperlukan',
        pesan: 'Masuk ke akun Anda untuk memakai ME Pay.',
        labelAksi: 'Masuk sekarang',
        onAksi: _bukaLogin,
      );
    }

    if (_c.sedangMemuat && _c.dompet == null) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        children: [
          const SizedBox(height: AppSpace.s16),
          AppSkeleton.kotak(height: 140, radius: AppRadius.cardAll),
          const SizedBox(height: AppSpace.s20),
          for (var i = 0; i < 4; i++) ...[
            AppSkeleton.kotak(height: 64, radius: AppRadius.cardAll),
            const SizedBox(height: AppSpace.s12),
          ],
        ],
      );
    }

    if (_c.galat && _c.dompet == null) {
      return AppErrorState(
        pesan: _c.pesanGalat.isNotEmpty
            ? _c.pesanGalat
            : 'Gagal memuat saldo ME Pay.',
        onCobaLagi: _c.muat,
      );
    }

    final dompet = _c.dompet!;
    return RefreshIndicator(
      onRefresh: () => _c.muat(senyap: true),
      child: ListView(
        controller: _gulir,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s24),
        children: [
          const SizedBox(height: AppSpace.s8),
          _KartuSaldo(saldo: dompet.saldo),
          const SizedBox(height: AppSpace.s24),
          Text('Riwayat transaksi', style: AppText.title),
          const SizedBox(height: AppSpace.s12),
          if (_c.riwayat.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpace.s32),
              child: Center(
                child: Text(
                  'Belum ada transaksi.\nTop up untuk mulai memakai ME Pay.',
                  textAlign: TextAlign.center,
                  style: AppText.caption,
                ),
              ),
            )
          else
            for (final t in _c.riwayat) _BarisTransaksi(
              transaksi: t,
              onTap: t.topUp && t.menunggu ? () => _bukaTagihan(t) : null,
            ),
          if (_c.sedangMuatLagi)
            const Padding(
              padding: EdgeInsets.all(AppSpace.s16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        ],
      ),
    );
  }
}

class _KartuSaldo extends StatelessWidget {
  final int saldo;
  const _KartuSaldo({required this.saldo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1B1A),
        borderRadius: AppRadius.cardAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_balance_wallet_rounded,
                size: 18,
                color: Color(0xFFE9E3DF),
              ),
              SizedBox(width: AppSpace.s8),
              Text(
                'Saldo ME Pay',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.5,
                  color: Color(0xFFE9E3DF),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s12),
          Text(
            formatRupiah(saldo),
            key: const Key('saldo_me_pay'),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          const Text(
            'Top up lewat QRIS atau Virtual Account, lalu bayar pesanan tanpa menunggu.',
            style: TextStyle(fontSize: 12, height: 1.4, color: Color(0xCCFFFFFF)),
          ),
        ],
      ),
    );
  }
}

class _BarisTransaksi extends StatelessWidget {
  final TransaksiMePay transaksi;
  final VoidCallback? onTap;

  const _BarisTransaksi({required this.transaksi, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = transaksi;
    final berhasil = t.berhasil;
    final warnaNominal = !berhasil
        ? AppColors.onSurfaceMuted
        : (t.masuk ? AppColors.success : AppColors.onSurface);
    final subjudul = [
      AturanMePay.formatTanggal(t.dibuatPada),
      if (t.metode != null && t.topUp) AturanMePay.labelMetode(t.metode),
    ].where((e) => e.isNotEmpty).join(' • ');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: SoftCard(
        onTap: onTap,
        semanticLabel: AturanMePay.judulTransaksi(t),
        padding: const EdgeInsets.all(AppSpace.s14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.thumbAll,
              ),
              child: Icon(
                t.topUp
                    ? Icons.add_card_rounded
                    : (t.jenis == 'refund'
                          ? Icons.undo_rounded
                          : t.jenis == 'penyesuaian'
                          ? Icons.tune_rounded
                          : Icons.shopping_bag_outlined),
                size: 20,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AturanMePay.judulTransaksi(t), style: AppText.title),
                  const SizedBox(height: AppSpace.s2),
                  Text(subjudul, style: AppText.caption),
                  if (!berhasil) ...[
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      AturanMePay.labelStatus(t.status),
                      style: AppText.caption.copyWith(
                        color: t.menunggu
                            ? AppColors.warning
                            : AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Text(
              AturanMePay.nominalBertanda(t),
              style: AppText.title.copyWith(color: warnaNominal),
            ),
          ],
        ),
      ),
    );
  }
}
