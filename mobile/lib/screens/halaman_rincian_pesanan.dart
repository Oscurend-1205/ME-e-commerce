import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../enums.dart';
import '../constants.dart';
import '../models/pesanan.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../services/layanan_api.dart';
import '../services/layanan_fcm.dart';
import '../services/state_pengguna.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/app_toast.dart';
import '../widgets/circle_icon_button.dart';
import '../widgets/dialog_konfirmasi.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import 'halaman_ajukan_retur.dart';
import 'halaman_konfirmasi_cod.dart';
import 'halaman_lacak_pengiriman.dart';
import 'halaman_login.dart';
import 'halaman_pembayaran.dart';

/// Rincian pesanan (design_mobile.md): header Navigasi, kartu status,
/// info pengiriman + resi, item pesanan, rincian pembayaran, aksi status.
class HalamanRincianPesanan extends StatefulWidget {
  final int pesananId;

  const HalamanRincianPesanan({super.key, required this.pesananId});

  @override
  State<HalamanRincianPesanan> createState() => _HalamanRincianPesananState();
}

class _HalamanRincianPesananState extends State<HalamanRincianPesanan> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  String _pesanGalat = '';

  Pesanan? _pesanan;
  bool _sedangMemperbaruiStatus = false;

  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    StatePengguna.isLoggedInNotifier.addListener(_onAuthBerubah);
    if (StatePengguna.isLoggedInNotifier.value) {
      _muatRincianPesanan();
    } else {
      _keadaan = KeadaanMuat.kosong;
    }
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
    _timerOtomatis = Timer.periodic(const Duration(seconds: 15), (_) {
      _saatSinyal();
    });
    LayananFcm.sinyalPesanan.addListener(_saatSinyal);
  }

  void _saatSinyal() {
    if (mounted && _keadaan == KeadaanMuat.berhasil) {
      _muatRincianPesanan(senyap: true);
    }
  }

  Timer? _timerOtomatis;

  void _onAuthBerubah() {
    if (!mounted) return;
    if (StatePengguna.isLoggedInNotifier.value) {
      _muatRincianPesanan();
    } else {
      _tampilan.perbarui(() {
        _pesanan = null;
        _keadaan = KeadaanMuat.kosong;
      });
    }
  }

  @override
  void dispose() {
    _timerOtomatis?.cancel();
    LayananFcm.sinyalPesanan.removeListener(_saatSinyal);
    _tampilan.dispose();
    StatePengguna.isLoggedInNotifier.removeListener(_onAuthBerubah);
    super.dispose();
  }

  Future<void> _muatRincianPesanan({bool senyap = false}) async {
    if (!StatePengguna.isLoggedInNotifier.value) {
      _tampilan.perbarui(() {
        _keadaan = KeadaanMuat.kosong;
      });
      return;
    }

    if (!senyap) {
      _tampilan.perbarui(() {
        _keadaan = KeadaanMuat.memuat;
      });
    }

    final respon = await LayananApi.ambilRincianPesanan(widget.pesananId);

    if (!mounted) return;

    if (senyap) {
      // Polling latar: hanya terapkan bila berhasil dan tidak sedang aksi lain.
      if (!respon.berhasil ||
          respon.data is! Map<String, dynamic> ||
          _sedangMemperbaruiStatus) {
        return;
      }
      final baru = Pesanan.fromJson(respon.data as Map<String, dynamic>);
      final lama = _pesanan;
      if (lama != null &&
          lama.status == baru.status &&
          lama.nomorResi == baru.nomorResi &&
          lama.indeksPemberhentian == baru.indeksPemberhentian) {
        return;
      }
      _tampilan.perbarui(() {
        _pesanan = baru;
        _keadaan = KeadaanMuat.berhasil;
      });
      return;
    }

    if (respon.berhasil && respon.data != null) {
      final p = Pesanan.fromJson(respon.data as Map<String, dynamic>);
      _tampilan.perbarui(() {
        _pesanan = p;
        _keadaan = KeadaanMuat.berhasil;
      });

      // Jika status masih menunggu pembayaran, cek status ke Midtrans untuk sinkronisasi
      if (p.status.toLowerCase() == 'menunggu_pembayaran' &&
          p.snapToken != null &&
          p.snapToken!.isNotEmpty) {
        _cekStatusPembayaranMidtrans(p.nomorPesanan);
      }
    } else {
      _tampilan.perbarui(() {
        _keadaan = respon.code == '404'
            ? KeadaanMuat.kosong
            : KeadaanMuat.galat;
        _pesanGalat = respon.message;
      });
    }
  }

  Future<void> _cekStatusPembayaranMidtrans(String nomorPesanan) async {
    try {
      final respon = await LayananApi.cekStatusPembayaran(nomorPesanan);
      if (respon.berhasil && respon.data != null) {
        final data = respon.data as Map<String, dynamic>;
        final statusPesanan = data['status_pesanan'] as String? ?? '';
        // Jika status sudah berubah, reload rincian pesanan
        if (statusPesanan != 'menunggu_pembayaran' && mounted) {
          _muatRincianPesanan();
        }
      }
    } catch (_) {
      // Abaikan error silent check
    }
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

    _tampilan.perbarui(() {
      _sedangMemperbaruiStatus = true;
    });

    final respon = await LayananApi.ubahStatusPesanan(
      widget.pesananId,
      statusBaru,
    );

    if (!mounted) return;

    _tampilan.perbarui(() {
      _sedangMemperbaruiStatus = false;
    });

    if (respon.berhasil) {
      AppToast.tampilkan(
        context,
        pesan: 'Status pesanan berhasil diperbarui menjadi "$statusBaru".',
        ikon: Icons.check_circle_rounded,
      );
      _muatRincianPesanan();
    } else {
      AppToast.tampilkan(
        context,
        pesan: respon.message,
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
    ).then((_) => _muatRincianPesanan());
  }

  Future<void> _tampilkanDialogUbahMetode(Pesanan pesanan) async {
    final total = pesanan.total;
    if (total > 2500000) {
      AppToast.tampilkan(
        context,
        pesan:
            'COD hanya tersedia untuk pesanan maksimal ${formatRupiah(2500000)}.',
        ikon: Icons.info_outline_rounded,
      );
      return;
    }

    final TextEditingController alasanController = TextEditingController();
    String? alasanTerpilih;

    final daftarAlasan = [
      'Saldo e-wallet / rekening tidak mencukupi',
      'Midtrans mengalami gangguan teknis',
      'Lebih nyaman membayar saat barang tiba',
      'Tidak memiliki metode pembayaran online',
      'Alasan lainnya (tulis di bawah)',
    ];

    final hasil = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                      final terpilih = alasanTerpilih == alasan;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s8),
                        child: GestureDetector(
                          onTap: () {
                            setModalState(() => alasanTerpilih = alasan);
                          },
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
                    if (alasanTerpilih != null &&
                        alasanTerpilih!.contains('lainnya')) ...[
                      const SizedBox(height: AppSpace.s8),
                      TextField(
                        controller: alasanController,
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
                            borderSide: const BorderSide(color: AppColors.primary),
                          ),
                        ),
                        style: AppText.body,
                      ),
                    ],
                    const SizedBox(height: AppSpace.s20),
                    PrimaryPillButton(
                      label: 'Konfirmasi ganti ke COD',
                      onPressed: alasanTerpilih == null
                          ? null
                          : () {
                              final alasanFinal =
                                  alasanTerpilih!.contains('lainnya') &&
                                          alasanController.text.isNotEmpty
                                      ? alasanController.text
                                      : alasanTerpilih!;
                              Navigator.pop(ctx, {'alasan': alasanFinal});
                            },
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

    _tampilan.perbarui(() => _sedangMemperbaruiStatus = true);

    try {
      final respon = await LayananApi.fallbackCod(
        pesananId: pesanan.id,
        alasan: hasil['alasan'] ?? 'Pengguna memilih COD dari rincian pesanan',
      );

      if (!mounted) return;
      _tampilan.perbarui(() => _sedangMemperbaruiStatus = false);

      if (respon.berhasil) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanKonfirmasiCod(
              pesananId: pesanan.id,
              dataPesananAwal: respon.data as Map<String, dynamic>?,
            ),
          ),
        ).then((_) => _muatRincianPesanan());
      } else {
        AppToast.tampilkan(
          context,
          pesan: respon.message,
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      }
    } catch (e) {
      if (mounted) {
        _tampilan.perbarui(() => _sedangMemperbaruiStatus = false);
        AppToast.tampilkan(
          context,
          pesan: 'Gagal mengganti ke COD: $e',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      }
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
      listenable: _tampilan,
      builder: (context, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: StatePengguna.isLoggedInNotifier,
          builder: (context, isLoggedIn, _) {
            if (isLoggedIn &&
                _pesanan == null &&
                _keadaan != KeadaanMuat.memuat) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted &&
                    StatePengguna.isLoggedInNotifier.value &&
                    _keadaan != KeadaanMuat.memuat) {
                  _muatRincianPesanan();
                }
              });
            }

            return AppScaffold(
              bodyPadding: EdgeInsets.zero,
              header: HeaderNavigasi(
                judul: 'Rincian pesanan',
                onKembali: () => Navigator.pop(context),
                aksiKanan: _keadaan == KeadaanMuat.berhasil
                    ? CircleIconButton(
                        ikon: Icons.refresh_rounded,
                        tooltip: 'Muat ulang',
                        onTap: _muatRincianPesanan,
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
    switch (_keadaan) {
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
          pesan: _pesanGalat.isNotEmpty
              ? _pesanGalat
              : 'Gagal memuat pesanan.',
          onCobaLagi: _muatRincianPesanan,
        );
      case KeadaanMuat.berhasil:
        final pesanan = _pesanan!;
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
                              (pesanan.metodePembayaran!
                                      .toLowerCase()
                                      .contains('cod') ||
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
                          ] else if (pesanan.status == 'menunggu_pembayaran') ...[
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
                                onPressed: () => _tampilkanDialogUbahMetode(pesanan),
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
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.namaProduk,
                                        style: AppText.title.copyWith(fontSize: 13),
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
                          const SizedBox(height: AppSpace.s8),
                          _barisRincian(
                            'Ongkos kirim',
                            formatRupiah(pesanan.ongkir),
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
                                  style: AppText.priceSmall.copyWith(fontSize: 17),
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
                    if (_sedangMemperbaruiStatus)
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
                Text('Nomor resi', style: AppText.label.copyWith(fontSize: 10)),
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
        pesan:
            'Pembayaran Anda sedang dalam proses verifikasi sistem/admin.',
      );
    }

    if (status == 'dibayar') {
      return _kotakInfoStatus(
        ikon: Icons.inventory_2_outlined,
        judul: 'Pembayaran diterima',
        pesan:
            'Pesanan Anda sedang menunggu giliran pengemasan oleh atelier.',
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
                Text(
                  judul,
                  style: AppText.title.copyWith(fontSize: 13),
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  pesan,
                  style: AppText.caption.copyWith(height: 1.4),
                ),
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
    if (berhasil == true && mounted) _muatRincianPesanan();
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
                child: Text('Retur & refund', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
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
