import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../motion/pressable_scale.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../data/me_pay_repository_impl.dart';
import '../domain/aturan_me_pay.dart';
import '../domain/dompet_me_pay.dart';
import '../domain/me_pay_repository.dart';
import '../domain/transaksi_me_pay.dart';
import '../domain/usecases/buat_topup.dart';
import '../domain/usecases/cek_topup.dart';
import 'halaman_bayar_topup_me_pay.dart';
import 'topup_me_pay_controller.dart';

/// Pilih nominal dan metode top up. Top up HANYA lewat QRIS atau Virtual Account
/// (Midtrans). Setelah tagihan dibuat, layar berganti ke layar pembayaran dan
/// mengembalikan `true` ke pemanggil bila saldo berhasil bertambah.
class HalamanTopUpMePay extends StatefulWidget {
  final DompetMePay dompet;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final MePayRepository repositori;

  const HalamanTopUpMePay({
    super.key,
    required this.dompet,
    this.repositori = const MePayRepositoryImpl(),
  });

  @override
  State<HalamanTopUpMePay> createState() => _HalamanTopUpMePayState();
}

class _HalamanTopUpMePayState extends State<HalamanTopUpMePay> {
  late final TopUpMePayController _c = TopUpMePayController(
    buat: BuatTopUp(widget.repositori),
    dompet: widget.dompet,
  );
  final TextEditingController _teks = TextEditingController();

  @override
  void dispose() {
    _teks.dispose();
    _c.dispose();
    super.dispose();
  }

  void _pilihCepat(int nilai) {
    _teks.text = nilai.toString();
    _teks.selection = TextSelection.collapsed(offset: _teks.text.length);
    _c.pilihNominal(nilai);
  }

  Future<void> _lanjut() async {
    final hasil = await _c.lanjut();
    if (!mounted || hasil == null) return;

    switch (hasil) {
      case Sukses<TransaksiMePay>(:final data):
        Navigator.pushReplacement<bool, bool>(
          context,
          MaterialPageRoute<bool>(
            builder: (_) => HalamanBayarTopUpMePay(
              transaksi: data,
              cek: CekTopUp(widget.repositori),
            ),
          ),
        );
      case Gagal<TransaksiMePay>(:final pesan, :final kode):
        // Galat nominal/bank sudah tampil inline; sisanya lewat toast.
        if (kode != '422') {
          AppToast.tampilkan(
            context,
            pesan: pesan,
            ikon: Icons.error_outline_rounded,
            warnaIkon: AppColors.danger,
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => AppScaffold(
        header: HeaderNavigasi(
          judul: 'Top up ME Pay',
          onKembali: () => Navigator.maybePop(context),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: AppSpace.s24),
          children: [
            const SizedBox(height: AppSpace.s8),
            _bangunNominal(),
            const SizedBox(height: AppSpace.s24),
            _bangunMetode(),
            if (_c.pesanGalat.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s16),
              Text(
                _c.pesanGalat,
                key: const Key('galat_topup'),
                style: AppText.caption.copyWith(color: AppColors.danger),
              ),
            ],
          ],
        ),
        bottomPanel: PrimaryPillButton(
          label: 'Lanjut ke pembayaran',
          ikonAkhir: Icons.arrow_forward_rounded,
          loading: _c.sedangMemproses,
          onPressed: _c.bisaLanjut ? _lanjut : null,
        ),
      ),
    );
  }

  Widget _bangunNominal() {
    final galat = _c.galatNominal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nominal top up', style: AppText.title),
        const SizedBox(height: AppSpace.s12),
        TextField(
          controller: _teks,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: _c.ubahNominalDariTeks,
          style: AppText.h2,
          decoration: InputDecoration(
            prefixText: 'Rp ',
            hintText: '0',
            errorText: galat,
            helperText:
                'Min. ${formatRupiah(widget.dompet.minTopUp)} • Maks. ${formatRupiah(widget.dompet.maksTopUp)}',
            border: OutlineInputBorder(borderRadius: AppRadius.cardAll),
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final n in AturanMePay.nominalCepat)
              ChoiceChip(
                label: Text(formatRupiah(n)),
                selected: _c.nominal == n,
                onSelected: (_) => _pilihCepat(n),
              ),
          ],
        ),
      ],
    );
  }

  Widget _bangunMetode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Metode pembayaran', style: AppText.title),
        const SizedBox(height: AppSpace.s12),
        _KartuMetode(
          kunci: const Key('metode_qris'),
          judul: 'QRIS',
          deskripsi: 'Scan dengan e-wallet atau mobile banking apa pun.',
          ikon: Icons.qr_code_2_rounded,
          terpilih: _c.metode == 'qris',
          onTap: () => _c.pilihMetode('qris'),
        ),
        const SizedBox(height: AppSpace.s12),
        _KartuMetode(
          kunci: const Key('metode_va'),
          judul: 'Virtual Account',
          deskripsi: 'Transfer ke nomor Virtual Account bank pilihan Anda.',
          ikon: Icons.account_balance_rounded,
          terpilih: _c.metode == 'va',
          onTap: () => _c.pilihMetode('va'),
          anak: _c.metode == 'va'
              ? Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: [
                    for (final b in widget.dompet.bankVa)
                      ChoiceChip(
                        key: Key('bank_${b.kode}'),
                        label: Text(b.nama),
                        selected: _c.bank == b.kode,
                        onSelected: (_) => _c.pilihBank(b.kode),
                      ),
                  ],
                )
              : null,
        ),
      ],
    );
  }
}

class _KartuMetode extends StatelessWidget {
  final Key kunci;
  final String judul;
  final String deskripsi;
  final IconData ikon;
  final bool terpilih;
  final VoidCallback onTap;
  final Widget? anak;

  const _KartuMetode({
    required this.kunci,
    required this.judul,
    required this.deskripsi,
    required this.ikon,
    required this.terpilih,
    required this.onTap,
    this.anak,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      key: kunci,
      jenis: JenisTekan.kartu,
      onTap: onTap,
      semanticLabel: 'Pilih $judul',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpace.s16),
        decoration: BoxDecoration(
          color: terpilih
              ? AppColors.primary.withValues(alpha: 0.06)
              : AppColors.surface,
          borderRadius: AppRadius.cardAll,
          border: Border.all(
            color: terpilih ? AppColors.primary : AppColors.divider,
            width: terpilih ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ikon, size: 24, color: AppColors.onSurface),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(judul, style: AppText.title),
                      const SizedBox(height: AppSpace.s2),
                      Text(deskripsi, style: AppText.caption),
                    ],
                  ),
                ),
                Icon(
                  terpilih
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: terpilih ? AppColors.primary : AppColors.onSurfaceMuted,
                ),
              ],
            ),
            if (anak != null) ...[
              const SizedBox(height: AppSpace.s12),
              anak!,
            ],
          ],
        ),
      ),
    );
  }
}
