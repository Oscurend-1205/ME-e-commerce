import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../constants.dart';
import '../../../models/pesanan.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../services/layanan_fcm.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/dialog_konfirmasi.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../retur/presentation/halaman_ajukan_retur.dart';
import '../../pembayaran/presentation/halaman_konfirmasi_cod.dart';
import '../../lacak_pengiriman/presentation/halaman_lacak_pengiriman.dart';
import '../../auth/presentation/halaman_login.dart';
import '../../pembayaran/presentation/halaman_pembayaran.dart';
import '../../checkout/domain/aturan_pembayaran.dart';
import '../data/rincian_pesanan_repository_impl.dart';
import '../domain/aturan_rincian_pesanan.dart';
import '../domain/rincian_pesanan_repository.dart';
import '../domain/usecases/alihkan_pesanan_ke_cod.dart';
import '../domain/usecases/muat_rincian_pesanan.dart';
import '../domain/usecases/sinkronkan_pembayaran.dart';
import '../domain/usecases/ubah_status_pesanan.dart';
import 'pilihan_alasan_cod.dart';
import 'rincian_pesanan_controller.dart';

/// Rincian pesanan (design_mobile.md): header Navigasi, kartu status,
/// info pengiriman + resi, item pesanan, rincian pembayaran, aksi status.
class HalamanRincianPesanan extends StatefulWidget {
  final int pesananId;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final RincianPesananRepository repositori;

  /// Interval pemuatan latar otomatis. Null = nonaktif (tes).
  final Duration? intervalMuatanLatar;

  const HalamanRincianPesanan({
    super.key,
    required this.pesananId,
    this.repositori = const RincianPesananRepositoryImpl(),
    this.intervalMuatanLatar = const Duration(seconds: 15),
  });

  @override
  State<HalamanRincianPesanan> createState() => _HalamanRincianPesananState();
}

class _HalamanRincianPesananState extends State<HalamanRincianPesanan> {
  late final RincianPesananController _c = RincianPesananController(
    pesananId: widget.pesananId,
    muat: MuatRincianPesanan(widget.repositori),
    sinkron: SinkronkanPembayaran(widget.repositori),
    ubahStatus: UbahStatusPesanan(widget.repositori),
    alihkanKeCod: AlihkanPesananKeCod(widget.repositori),
    sudahLogin: () => StatePengguna.isLoggedInNotifier.value,
  );

  bool _animasiMasuk = true;
  Timer? _timerOtomatis;

  @override
  void initState() {
    super.initState();
    StatePengguna.isLoggedInNotifier.addListener(_onAuthBerubah);
    _c.mulai();
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
    final interval = widget.intervalMuatanLatar;
    if (interval != null) {
      _timerOtomatis = Timer.periodic(interval, (_) => _c.muatSenyap());
    }
    LayananFcm.sinyalPesanan.addListener(_saatSinyal);
  }

  void _saatSinyal() {
    if (mounted) _c.muatSenyap();
  }

  void _onAuthBerubah() {
    if (mounted) _c.saatAuthBerubah();
  }

  @override
  void dispose() {
    _timerOtomatis?.cancel();
    LayananFcm.sinyalPesanan.removeListener(_saatSinyal);
    StatePengguna.isLoggedInNotifier.removeListener(_onAuthBerubah);
    _c.dispose();
    super.dispose();
  }

  Future<void> _ubahStatus(String statusBaru, {String? dialogPesan}) async {
    if (dialogPesan != null) {
      final konfirmasi = await tampilkanDialogKonfirmasi(
        context,
        judul: 'Konfirmasi Perubahan Status',
        pesan: dialogPesan,
        teksKonfirmasi: 'LANJUTKAN',
      );
      if (!konfirmasi || !mounted) return;
    }

    final hasil = await _c.ubahStatus(statusBaru);
    if (!mounted) return;

    switch (hasil) {
      case Sukses():
        AppToast.tampilkan(
          context,
          pesan: 'Status pesanan berhasil diperbarui menjadi "$statusBaru".',
          ikon: Icons.check_circle_rounded,
        );
      case Gagal(:final pesan):
        AppToast.tampilkan(
          context,
          pesan: pesan,
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
    }
  }

  void _bukaPembayaranMidtrans(Pesanan pesanan) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HalamanPembayaran(
          pesananId: pesanan.id,
          snapToken: pesanan.snapToken ?? '',
          redirectUrl: pesanan.redirectUrl,
          qrUrl: pesanan.qrUrl,
          qrString: pesanan.qrString,
          nomorPesanan: pesanan.nomorPesanan,
          total: pesanan.total,
        ),
      ),
    ).then((_) => _c.muat());
  }

  Future<void> _tampilkanDialogUbahMetode(Pesanan pesanan) async {
    final total = pesanan.total;
    if (AturanRincianPesanan.codMelebihiBatas(total)) {
      AppToast.tampilkan(
        context,
        pesan:
            'COD hanya tersedia untuk pesanan maksimal ${formatRupiah(AturanPembayaran.batasCod)}.',
        ikon: Icons.info_outline_rounded,
      );
      return;
    }

    final pilihan = PilihanAlasanCod();
    const daftarAlasan = AturanRincianPesanan.daftarAlasanCod;

    final hasil = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return ListenableBuilder(
          listenable: pilihan,
          builder: (context, _) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.panel),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 24,
                    offset: Offset(0, -8),
                  ),
                ],
              ),
              padding: EdgeInsets.only(
                left: AppSpace.s20,
                right: AppSpace.s20,
                top: AppSpace.s20,
                bottom: MediaQuery.of(context).viewInsets.bottom + AppSpace.s24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: AppSpace.s16),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: AppRadius.pillAll,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ubah metode pembayaran',
                                style: AppText.h2.copyWith(fontSize: 18),
                              ),
                              const SizedBox(height: AppSpace.s2),
                              Text(
                                'Ganti ke bayar di tempat (COD)',
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                        CircleIconButton(
                          ikon: Icons.close_rounded,
                          tooltip: 'Tutup',
                          onTap: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s16),
                    Container(
                      padding: const EdgeInsets.all(AppSpace.s12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: AppRadius.cardAll,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: AppColors.onSurface,
                          ),
                          const SizedBox(width: AppSpace.s8),
                          Expanded(
                            child: Text(
                              'Anda akan membayar ${formatRupiah(total)} tunai kepada kurir saat pesanan sampai.',
                              style: AppText.caption.copyWith(height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                    Text('Pilih alasan perubahan', style: AppText.title),
                    const SizedBox(height: AppSpace.s8),
                    ...daftarAlasan.map((alasan) {
                      final terpilih = pilihan.terpilih == alasan;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s8),
                        child: GestureDetector(
                          onTap: () => pilihan.pilih(alasan),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s16,
                              vertical: AppSpace.s12,
                            ),
                            decoration: BoxDecoration(
                              color: terpilih
                                  ? AppColors.primary.withValues(alpha: 0.06)
                                  : AppColors.surface,
                              borderRadius: AppRadius.cardAll,
                              border: Border.all(
                                color: terpilih
                                    ? AppColors.primary
                                    : AppColors.divider,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  terpilih
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: 18,
                                  color: terpilih
                                      ? AppColors.primary
                                      : AppColors.onSurfaceMuted,
                                ),
                                const SizedBox(width: AppSpace.s12),
                                Expanded(
                                  child: Text(
                                    alasan,
                                    style: AppText.body.copyWith(
                                      color: terpilih
                                          ? AppColors.onSurface
                                          : AppColors.onSurfaceMuted,
                                      fontWeight: terpilih
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    if (pilihan.alasanLain) ...[
                      const SizedBox(height: AppSpace.s8),
                      TextField(
                        controller: pilihan.teks,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'Tulis alasan Anda…',
                          hintStyle: AppText.caption,
                          filled: true,
                          fillColor: AppColors.surfaceMuted,
                          contentPadding: const EdgeInsets.all(AppSpace.s12),
                          border: OutlineInputBorder(
                            borderRadius: AppRadius.cardAll,
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppRadius.cardAll,
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: AppRadius.cardAll,
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        style: AppText.body,
                      ),
                    ],
                    const SizedBox(height: AppSpace.s20),
                    PrimaryPillButton(
                      label: 'Konfirmasi ganti ke COD',
                      onPressed: pilihan.terpilih == null
                          ? null
                          : () => Navigator.pop(ctx, {
                              'alasan': pilihan.alasanAkhir,
                            }),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (hasil == null || !mounted) return;

    final respon = await _c.alihkanKeCod(hasil['alasan'] ?? '');
    if (!mounted) return;

    switch (respon) {
      case Sukses(:final data):
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanKonfirmasiCod(
              pesananId: pesanan.id,
              dataPesananAwal: data,
            ),
          ),
        ).then((_) => _c.muat());
      case Gagal(:final pesan):
        AppToast.tampilkan(
          context,
          pesan: pesan,
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
    }
  }

  Color _warnaStatus(String status) {
    switch (status.toLowerCase()) {
      case 'menunggu_pembayaran':
        return const Color(0xFFC77700);
      case 'menunggu_verifikasi':
        return const Color(0xFFB5651D);
      case 'menunggu_konfirmasi':
        return const Color(0xFF1E6091);
      case 'dibayar':
        return const Color(0xFF184E77);
      case 'diproses':
        return const Color(0xFF168AAD);
      case 'dikirim':
        return const Color(0xFF52B69A);
      case 'selesai':
        return const Color(0xFF2D6A4F);
      case 'dibatalkan':
        return AppColors.danger;
      default:
        return AppColors.onSurfaceMuted;
    }
  }

  String _labelStatus(String status) {
    switch (status.toLowerCase()) {
      case 'menunggu_pembayaran':
        return 'Menunggu pembayaran';
      case 'menunggu_verifikasi':
        return 'Menunggu verifikasi COD';
      case 'menunggu_konfirmasi':
        return 'Menunggu konfirmasi';
      case 'dibayar':
        return 'Sudah dibayar';
      case 'diproses':
        return 'Sedang diproses';
      case 'dikirim':
        return 'Dalam pengiriman';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: StatePengguna.isLoggedInNotifier,
          builder: (context, isLoggedIn, _) {
            return AppScaffold(
              bodyPadding: EdgeInsets.zero,
              header: HeaderNavigasi(
                judul: 'Rincian pesanan',
                onKembali: () => Navigator.pop(context),
                aksiKanan: _c.keadaan == KeadaanMuat.berhasil
                    ? CircleIconButton(
                        ikon: Icons.refresh_rounded,
                        tooltip: 'Muat ulang',
                        onTap: _c.muat,
                      )
                    : null,
              ),
              body: _bangunKonten(),
            );
          },
        );
      },
    );
  }

  Widget _bangunKonten() {
    switch (_c.keadaan) {
      case KeadaanMuat.memuat:
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          children: [
            const SizedBox(height: AppSpace.s16),
            AppSkeleton.kotak(height: 90, radius: AppRadius.cardAll),
            const SizedBox(height: AppSpace.s16),
            AppSkeleton.kotak(height: 160, radius: AppRadius.cardAll),
            const SizedBox(height: AppSpace.s16),
            AppSkeleton.kotak(height: 120, radius: AppRadius.cardAll),
          ],
        );
      case KeadaanMuat.kosong:
        final belumLogin = !StatePengguna.isLoggedInNotifier.value;
        return belumLogin
            ? AppEmptyState(
                ikon: Icons.lock_outline_rounded,
                judul: 'Masuk diperlukan',
                pesan:
                    'Silakan masuk untuk melihat detail pesanan dan pelacakan.',
                labelAksi: 'Masuk sekarang',
                onAksi: () async {
                  final berhasil = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => const HalamanLogin()),
                  );
                  if (berhasil == true && mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            HalamanRincianPesanan(pesananId: widget.pesananId),
                      ),
                    );
                  }
                },
              )
            : AppEmptyState(
                ikon: Icons.receipt_long_outlined,
                judul: 'Pesanan tidak ditemukan',
                labelAksi: 'Kembali',
                onAksi: () => Navigator.pop(context),
              );
      case KeadaanMuat.galat:
        return AppErrorState(
          pesan: _c.pesanGalat.isNotEmpty
              ? _c.pesanGalat
              : 'Gagal memuat pesanan.',
          onCobaLagi: _c.muat,
        );
      case KeadaanMuat.berhasil:
        final pesanan = _c.pesanan!;
        final warna = _warnaStatus(pesanan.status);
        final masuk = _animasiMasuk;

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            // Kartu status pesanan
            FadeSlideIn(
              aktif: masuk,
              dari: const Offset(0, 16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
                child: SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Status', style: AppText.label),
                                const SizedBox(height: AppSpace.s8),
                                Text(
                                  pesanan.nomorPesanan,
                                  style: AppText.title.copyWith(fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpace.s12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s12,
                              vertical: AppSpace.s6,
                            ),
                            decoration: BoxDecoration(
                              color: warna.withValues(alpha: 0.1),
                              borderRadius: AppRadius.pillAll,
                              border: Border.all(
                                color: warna.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              _labelStatus(pesanan.status),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: warna,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (pesanan.createdAt != null) ...[
                        const SizedBox(height: AppSpace.s6),
                        Text(
                          'Waktu: ${pesanan.createdAt}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),

            // Info pengiriman
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul,
              dari: const Offset(0, 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Informasi pengiriman', style: AppText.title),
                    const SizedBox(height: AppSpace.s12),
                    SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pesanan.namaPenerima,
                            style: AppText.title.copyWith(fontSize: 14),
                          ),
                          if ((pesanan.teleponPenerima ?? '').isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              pesanan.teleponPenerima!,
                              style: AppText.caption,
                            ),
                          ],
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            pesanan.alamat,
                            style: AppText.body.copyWith(
                              color: AppColors.onSurfaceMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s12),
                          Text(
                            'Kurir: ${pesanan.namaKurir}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption,
                          ),
                          if (pesanan.nomorResi != null &&
                              pesanan.nomorResi!.isNotEmpty)
                            _bangunInfoResi(pesanan),
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            'Metode: ${pesanan.metodePembayaran}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption,
                          ),
                          if (pesanan.metodePembayaran != null &&
                              (pesanan.metodePembayaran!.toLowerCase().contains(
                                    'cod',
                                  ) ||
                                  pesanan.metodePembayaran!
                                      .toLowerCase()
                                      .contains('tunai'))) ...[
                            const SizedBox(height: AppSpace.s12),
                            Container(
                              padding: const EdgeInsets.all(AppSpace.s12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: AppRadius.cardAll,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: AppColors.onSurface,
                                  ),
                                  const SizedBox(width: AppSpace.s8),
                                  Expanded(
                                    child: Text(
                                      'Siapkan uang pas ${formatRupiah(pesanan.total)} saat kurir tiba.',
                                      style: AppText.caption.copyWith(
                                        color: AppColors.onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (pesanan.status ==
                              'menunggu_pembayaran') ...[
                            const SizedBox(height: AppSpace.s16),
                            PrimaryPillButton(
                              label: 'Bayar sekarang',
                              ikonAkhir: Icons.payment_rounded,
                              onPressed: () => _bukaPembayaranMidtrans(pesanan),
                            ),
                            if (pesanan.total <= 2500000) ...[
                              const SizedBox(height: AppSpace.s8),
                              SecondaryPillButton(
                                label: 'Ganti ke COD',
                                ikon: Icons.swap_horiz_rounded,
                                onPressed: () =>
                                    _tampilkanDialogUbahMetode(pesanan),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),

            // Item pesanan
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul * 2,
              dari: const Offset(0, 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Item pesanan', style: AppText.title),
                    const SizedBox(height: AppSpace.s12),
                    if (pesanan.detail != null && pesanan.detail!.isNotEmpty)
                      ...pesanan.detail!.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.s12),
                          child: SoftCard(
                            padding: const EdgeInsets.all(AppSpace.s14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: AppRadius.thumbAll,
                                  child: SizedBox(
                                    width: 52,
                                    height: 64,
                                    child: FotoDummy.bangunGambar(
                                      url:
                                          item.gambar != null &&
                                              item.gambar!.isNotEmpty
                                          ? '${Konstan.storageUrl}/${item.gambar}'
                                          : '${Konstan.storageUrl}/${item.id}.jpg',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpace.s14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.namaProduk,
                                        style: AppText.title.copyWith(
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpace.s4),
                                      Text(
                                        'Ukuran: ${item.ukuran} · ${item.warna}',
                                        style: AppText.caption,
                                      ),
                                      const SizedBox(height: AppSpace.s4),
                                      Text(
                                        '${item.jumlah} × ${formatRupiah(item.hargaSatuan)}',
                                        style: AppText.caption.copyWith(
                                          color: AppColors.onSurfaceMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpace.s8),
                                Flexible(
                                  child: Text(
                                    formatRupiah(item.subtotal),
                                    textAlign: TextAlign.right,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.title.copyWith(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Text(
                        'Item pesanan tidak dimuat.',
                        style: AppText.caption,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),

            // Rincian pembayaran
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul * 3,
              dari: const Offset(0, 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rincian pembayaran', style: AppText.title),
                    const SizedBox(height: AppSpace.s12),
                    SoftCard(
                      child: Column(
                        children: [
                          _barisRincian(
                            'Subtotal produk',
                            formatRupiah(pesanan.subtotal),
                          ),
                          if (pesanan.diskon > 0) ...[
                            const SizedBox(height: AppSpace.s8),
                            _barisRincian(
                              'Diskon ${pesanan.kodePromo ?? ''}'.trim(),
                              '-${formatRupiah(pesanan.diskon)}',
                            ),
                          ],
                          const SizedBox(height: AppSpace.s8),
                          _barisRincian(
                            'Ongkos kirim',
                            formatRupiah(pesanan.ongkir),
                          ),
                          const SizedBox(height: AppSpace.s8),
                          _barisRincian(
                            'Biaya penanganan',
                            formatRupiah(pesanan.biayaPenanganan),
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
                                Text(
                                  'Total pembayaran',
                                  style: AppText.label.copyWith(
                                    color: AppColors.onSurface,
                                  ),
                                ),
                                Text(
                                  formatRupiah(pesanan.total),
                                  style: AppText.priceSmall.copyWith(
                                    fontSize: 17,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),

            // Aksi status
            FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerJudul * 4,
              dari: const Offset(0, 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_c.sedangMemperbaruiStatus)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppSpace.s24),
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      )
                    else
                      _bangunAksiStatus(pesanan),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s40),
          ],
        );
    }
  }

  Widget _barisRincian(String label, String nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.caption),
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

  /// Kotak nomor resi: salin ke clipboard & buka halaman lacak.
  Widget _bangunInfoResi(Pesanan pesanan) {
    final resi = pesanan.nomorResi!;
    final urlLacak = pesanan.urlLacak;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s12),
      child: SoftCard(
        key: const Key('info_resi'),
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s16,
          AppSpace.s12,
          AppSpace.s4,
          AppSpace.s12,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.local_shipping_outlined,
              size: 18,
              color: AppColors.onSurface,
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nomor resi',
                    style: AppText.label.copyWith(fontSize: 10),
                  ),
                  const SizedBox(height: 2),
                  SelectableText(
                    resi,
                    style: AppText.title.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
            CircleIconButton(
              ikon: Icons.copy_rounded,
              tooltip: 'Salin nomor resi',
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: resi));
                if (!mounted) return;
                AppToast.tampilkan(
                  context,
                  pesan: 'Nomor resi disalin.',
                  ikon: Icons.copy_rounded,
                );
              },
            ),
            if ((urlLacak != null && urlLacak.isNotEmpty) ||
                pesanan.status == 'diproses' ||
                pesanan.status == 'dikirim' ||
                pesanan.status == 'selesai')
              SecondaryPillButton(
                label: 'Lacak',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HalamanLacakPengiriman(pesanan: pesanan),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _bangunAksiStatus(Pesanan pesanan) {
    final status = pesanan.status.toLowerCase();

    // Pesanan menunggu pembayaran online — tombol trigger Midtrans & batalkan
    if (status == 'menunggu_pembayaran') {
      return Column(
        children: [
          PrimaryPillButton(
            label: 'Bayar sekarang',
            ikonAkhir: Icons.payment_rounded,
            onPressed: () => _bukaPembayaranMidtrans(pesanan),
          ),
          const SizedBox(height: AppSpace.s8),
          SecondaryPillButton(
            label: 'Batalkan pesanan',
            ikon: Icons.cancel_outlined,
            teksWarna: AppColors.danger,
            borderWarna: AppColors.danger,
            onPressed: () => _ubahStatus(
              'dibatalkan',
              dialogPesan:
                  'Apakah Anda yakin ingin membatalkan pesanan ini? Stok varian akan otomatis dikembalikan ke katalog.',
            ),
          ),
        ],
      );
    }

    // Pesanan COD menunggu verifikasi admin — bisa batalkan sebelum diproses
    if (status == 'menunggu_verifikasi') {
      return Column(
        children: [
          _kotakInfoStatus(
            ikon: Icons.hourglass_top_rounded,
            judul: 'Menunggu verifikasi admin (COD)',
            pesan:
                'Pesanan COD Anda sedang ditinjau oleh admin. Anda masih bisa membatalkan sebelum pesanan diproses.',
            warna: const Color(0xFFB5651D),
          ),
          const SizedBox(height: AppSpace.s12),
          SecondaryPillButton(
            label: 'Batalkan pesanan COD',
            teksWarna: AppColors.danger,
            borderWarna: AppColors.danger,
            onPressed: () => _ubahStatus(
              'dibatalkan',
              dialogPesan:
                  'Apakah Anda yakin ingin membatalkan pesanan COD ini? Stok varian akan otomatis dikembalikan ke katalog.',
            ),
          ),
        ],
      );
    }

    if (status == 'menunggu_konfirmasi') {
      return _kotakInfoStatus(
        ikon: Icons.schedule_rounded,
        judul: 'Menunggu konfirmasi pembayaran',
        pesan: 'Pembayaran Anda sedang dalam proses verifikasi sistem/admin.',
      );
    }

    if (status == 'dibayar') {
      return _kotakInfoStatus(
        ikon: Icons.inventory_2_outlined,
        judul: 'Pembayaran diterima',
        pesan: 'Pesanan Anda sedang menunggu giliran pengemasan oleh atelier.',
      );
    }

    if (status == 'diproses') {
      return _kotakInfoStatus(
        ikon: Icons.archive_outlined,
        judul: 'Pesanan sedang dikemas',
        pesan:
            'Tim atelier sedang mengemas pesanan dengan segel monogram dan segera menyerahkannya ke kurir.',
      );
    }

    if (status == 'dikirim') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Konfirmasi penerimaan:', style: AppText.label),
          const SizedBox(height: AppSpace.s10),
          PrimaryPillButton(
            label: 'Pesanan diterima (selesai)',
            ikonAkhir: Icons.check_rounded,
            onPressed: () => _ubahStatus('selesai'),
          ),
        ],
      );
    }

    final kotakStatus = _kotakInfoStatus(
      ikon: status == 'selesai'
          ? Icons.check_circle_outline_rounded
          : Icons.cancel_outlined,
      judul: status == 'selesai' ? 'Pesanan selesai' : 'Pesanan dibatalkan',
      pesan: status == 'selesai'
          ? 'Pesanan telah selesai. Terima kasih telah berbelanja di ME!'
          : 'Pesanan ini telah dibatalkan.',
    );

    if (status != 'selesai') return kotakStatus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kotakStatus,
        if (pesanan.retur != null) ...[
          const SizedBox(height: AppSpace.s12),
          _bangunInfoRetur(pesanan.retur!),
        ] else if (pesanan.returTersedia) ...[
          const SizedBox(height: AppSpace.s12),
          SecondaryPillButton(
            key: const Key('tombol_ajukan_retur'),
            label: 'Ajukan retur / refund',
            ikon: Icons.assignment_return_outlined,
            onPressed: () => _bukaFormRetur(pesanan),
          ),
          if (pesanan.batasRetur != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s8),
              child: Text(
                'Retur dapat diajukan hingga ${pesanan.batasRetur!.substring(0, 10)}.',
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
            ),
        ],
      ],
    );
  }

  Widget _kotakInfoStatus({
    required IconData ikon,
    required String judul,
    required String pesan,
    Color warna = AppColors.onSurface,
  }) {
    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 22, color: warna),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: AppText.title.copyWith(fontSize: 13)),
                const SizedBox(height: AppSpace.s4),
                Text(pesan, style: AppText.caption.copyWith(height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _bukaFormRetur(Pesanan pesanan) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => HalamanAjukanRetur(pesanan: pesanan)),
    );
    if (berhasil == true && mounted) _c.muat();
  }

  /// Status retur & refund beserta catatan dari toko.
  Widget _bangunInfoRetur(ReturPesanan retur) {
    final warna = switch (retur.status) {
      'ditolak' => AppColors.danger,
      'dana_dikembalikan' => const Color(0xFF2E7D32),
      _ => AppColors.onSurface,
    };

    return SoftCard(
      key: const Key('info_retur'),
      padding: const EdgeInsets.all(AppSpace.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_return_outlined,
                size: 18,
                color: AppColors.onSurface,
              ),
              const SizedBox(width: AppSpace.s8),
              const Expanded(
                child: Text(
                  'Retur & refund',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Text(
                retur.statusLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: warna,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          Text(
            '${retur.alasanLabel} — ${retur.keterangan}',
            style: AppText.caption.copyWith(height: 1.4),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            'Refund ke ${retur.namaBank} ${retur.nomorRekening} a.n. ${retur.namaPemilikRekening}',
            style: AppText.caption,
          ),
          if (retur.jumlahRefund != null) ...[
            const SizedBox(height: AppSpace.s6),
            Text(
              'Dana dikembalikan: ${formatRupiah(retur.jumlahRefund!)}',
              style: AppText.title.copyWith(fontSize: 14),
            ),
          ],
          if (retur.catatanAdmin != null && retur.catatanAdmin!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s8),
            Text(
              'Catatan toko: ${retur.catatanAdmin}',
              style: AppText.caption.copyWith(height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}
