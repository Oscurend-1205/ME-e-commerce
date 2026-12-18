import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../domain/transaksi_me_pay.dart';
import '../domain/usecases/cek_topup.dart';
import 'bayar_topup_controller.dart';

/// Layar bayar top up: tampilkan kode QRIS atau nomor Virtual Account, hitung mundur,
/// dan pantau status. Saldo dikreditkan server; layar ini hanya menampilkan hasilnya.
/// Mengembalikan `true` ke pemanggil bila top up berhasil.
class HalamanBayarTopUpMePay extends StatefulWidget {
  final TransaksiMePay transaksi;
  final CekTopUp cek;

  const HalamanBayarTopUpMePay({
    super.key,
    required this.transaksi,
    required this.cek,
  });

  @override
  State<HalamanBayarTopUpMePay> createState() => _HalamanBayarTopUpMePayState();
}

class _HalamanBayarTopUpMePayState extends State<HalamanBayarTopUpMePay> {
  late final BayarTopUpController _c = BayarTopUpController(
    transaksi: widget.transaksi,
    cek: widget.cek,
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

  void _salin(String teks, String label) {
    Clipboard.setData(ClipboardData(text: teks));
    AppToast.tampilkan(
      context,
      pesan: '$label disalin.',
      ikon: Icons.copy_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah) Navigator.pop(context, _c.berhasil);
      },
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => AppScaffold(
          header: HeaderNavigasi(
            judul: 'Pembayaran top up',
            onKembali: () => Navigator.pop(context, _c.berhasil),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: AppSpace.s24),
            children: [
              const SizedBox(height: AppSpace.s8),
              if (_c.berhasil)
                _bangunBerhasil()
              else if (_c.gagal || _c.kedaluwarsa)
                _bangunKedaluwarsa()
              else ...[
                _bangunRingkasan(),
                const SizedBox(height: AppSpace.s16),
                if (_c.transaksi.pakaiQris) _bangunQris() else _bangunVa(),
                const SizedBox(height: AppSpace.s16),
                _bangunPetunjuk(),
              ],
            ],
          ),
          bottomPanel: _bangunAksi(),
        ),
      ),
    );
  }

  Widget? _bangunAksi() {
    if (_c.berhasil) {
      return PrimaryPillButton(
        label: 'Selesai',
        onPressed: () => Navigator.pop(context, true),
      );
    }
    if (_c.gagal || _c.kedaluwarsa) {
      return SecondaryPillButton(
        label: 'Kembali',
        onPressed: () => Navigator.pop(context, false),
      );
    }
    return PrimaryPillButton(
      label: 'Saya sudah bayar, cek status',
      loading: _c.sedangMengecek,
      onPressed: _c.periksa,
    );
  }

  Widget _bangunRingkasan() {
    final t = _c.transaksi;
    return SoftCard(
      child: Column(
        children: [
          Text('Total pembayaran', style: AppText.caption),
          const SizedBox(height: AppSpace.s4),
          Text(
            formatRupiah(t.nominal),
            key: const Key('nominal_topup'),
            style: AppText.h1,
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            'Bayar dalam ${_c.waktuSisa}',
            key: const Key('sisa_waktu'),
            style: AppText.caption.copyWith(
              color: _c.detikSisa < 120 ? AppColors.danger : AppColors.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bangunQris() {
    final t = _c.transaksi;
    return SoftCard(
      child: Column(
        children: [
          Text('Scan kode QRIS', style: AppText.title),
          const SizedBox(height: AppSpace.s12),
          if (t.qrUrl != null && t.qrUrl!.isNotEmpty)
            Image.network(
              t.qrUrl!,
              key: const Key('gambar_qris'),
              width: 240,
              height: 240,
              errorBuilder: (_, _, _) => const _QrGagalMuat(),
            )
          else
            const _QrGagalMuat(),
          if (t.qrString != null && t.qrString!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s12),
            SecondaryPillButton(
              label: 'Salin kode QRIS',
              ikon: Icons.copy_rounded,
              onPressed: () => _salin(t.qrString!, 'Kode QRIS'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bangunVa() {
    final t = _c.transaksi;
    final nomor = t.vaNumber ?? '-';
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bank ${t.bank ?? ''}'.trim(), style: AppText.caption),
          const SizedBox(height: AppSpace.s4),
          Text('Nomor Virtual Account', style: AppText.title),
          const SizedBox(height: AppSpace.s8),
          SelectableText(
            nomor,
            key: const Key('nomor_va'),
            style: AppText.h2.copyWith(letterSpacing: 1.5),
          ),
          const SizedBox(height: AppSpace.s12),
          if (t.vaNumber != null)
            SecondaryPillButton(
              label: 'Salin nomor',
              ikon: Icons.copy_rounded,
              onPressed: () => _salin(t.vaNumber!, 'Nomor Virtual Account'),
            ),
        ],
      ),
    );
  }

  Widget _bangunPetunjuk() {
    final qris = _c.transaksi.pakaiQris;
    return Text(
      qris
          ? 'Buka aplikasi e-wallet atau mobile banking, pilih Scan/QRIS, lalu pindai kode di atas. '
                'Saldo bertambah otomatis setelah pembayaran terkonfirmasi.'
          : 'Transfer tepat sesuai nominal melalui ATM, mobile banking, atau internet banking ke nomor di atas. '
                'Saldo bertambah otomatis setelah pembayaran terkonfirmasi.',
      style: AppText.caption.copyWith(height: 1.5),
    );
  }

  Widget _bangunBerhasil() {
    final t = _c.transaksi;
    return SoftCard(
      child: Column(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 64,
            color: AppColors.success,
          ),
          const SizedBox(height: AppSpace.s12),
          Text('Top up berhasil', style: AppText.h2),
          const SizedBox(height: AppSpace.s8),
          Text(
            '+${formatRupiah(t.nominal)}',
            key: const Key('nominal_berhasil'),
            style: AppText.h1.copyWith(color: AppColors.success),
          ),
          if (t.saldoSesudah != null) ...[
            const SizedBox(height: AppSpace.s8),
            Text(
              'Saldo sekarang ${formatRupiah(t.saldoSesudah!)}',
              style: AppText.caption,
            ),
          ],
        ],
      ),
    );
  }

  Widget _bangunKedaluwarsa() {
    return SoftCard(
      child: Column(
        children: [
          const Icon(
            Icons.timer_off_outlined,
            size: 56,
            color: AppColors.danger,
          ),
          const SizedBox(height: AppSpace.s12),
          Text(
            _c.gagal ? 'Pembayaran gagal' : 'Tagihan kedaluwarsa',
            style: AppText.h2,
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            'Saldo Anda tidak berubah. Buat top up baru untuk mencoba lagi. '
            'Bila Anda sudah terlanjur membayar, saldo tetap masuk otomatis begitu pembayaran terkonfirmasi.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _QrGagalMuat extends StatelessWidget {
  const _QrGagalMuat();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      height: 240,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.cardAll,
      ),
      child: Text(
        'Kode QR tidak dapat dimuat.\nSalin kode QRIS di bawah.',
        textAlign: TextAlign.center,
        style: AppText.caption,
      ),
    );
  }
}
