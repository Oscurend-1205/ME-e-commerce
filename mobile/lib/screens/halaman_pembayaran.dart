import 'dart:async';
import 'dart:io' show Platform, Process;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kDebugMode, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart' as wf;
import 'package:webview_windows/webview_windows.dart' as ww;

import '../constants.dart';
import '../models/pesanan.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/circle_icon_button.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import 'halaman_konfirmasi_cod.dart';
import 'halaman_pembayaran_berhasil.dart';
import 'midtrans_web_helper.dart';

/// Halaman Pembayaran (design_mobile.md): header Navigasi, frame browser
/// Midtrans Snap di tengah, footer aksi dengan cek status + opsi COD.
class HalamanPembayaran extends StatefulWidget {
  final int pesananId;
  final String snapToken;
  final String nomorPesanan;
  final String? redirectUrl;
  final String? qrUrl;
  final String? qrString;
  final int? total;

  const HalamanPembayaran({
    super.key,
    required this.pesananId,
    required this.snapToken,
    required this.nomorPesanan,
    this.redirectUrl,
    this.qrUrl,
    this.qrString,
    this.total,
  });

  @override
  State<HalamanPembayaran> createState() => _HalamanPembayaranState();
}

class _HalamanPembayaranState extends State<HalamanPembayaran> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  // Mobile Controller (Android/iOS)
  wf.WebViewController? _mobileController;

  // Windows Controller (Windows Desktop)
  ww.WebviewController? _windowsController;
  bool _windowsInisialisasiSukses = false;

  bool _sedangMemuat = true;
  bool _sedangMemeriksa = false;
  bool _sedangMemprosesAksi = false;
  Timer? _pengecekanOtomatisTimer;

  Pesanan? _pesanan;

  bool get _isWindowsDesktop => !kIsWeb && Platform.isWindows;

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get _urlPembayaran {
    if (widget.redirectUrl != null && widget.redirectUrl!.isNotEmpty) {
      return widget.redirectUrl!;
    }
    if (_pesanan?.redirectUrl != null && _pesanan!.redirectUrl!.isNotEmpty) {
      return _pesanan!.redirectUrl!;
    }
    final token = widget.snapToken.isNotEmpty
        ? widget.snapToken
        : (_pesanan?.snapToken ?? '');
    if (token.isEmpty) {
      return '';
    }
    return '${Konstan.midtransRedirectBase}/$token';
  }

  int get _nominalTotal => widget.total ?? _pesanan?.total ?? 0;

  @override
  void initState() {
    super.initState();
    _muatRincianPesanan();
    _inisialisasiWebView();
    _mulaiPengecekanBerkala();
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _pengecekanOtomatisTimer?.cancel();
    if (_isWindowsDesktop) {
      _windowsController?.dispose();
    }
    super.dispose();
  }

  void _mulaiPengecekanBerkala() {
    // Polling status otomatis setiap 4 detik untuk responsivitas tinggi
    // saat pembeli membayar via Midtrans Payment Simulator di tab browser lain
    _pengecekanOtomatisTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _periksaStatusTanpaLoading();
    });
  }

  // =========================================================================
  //  INISIALISASI WEBVIEW SESUAI PLATFORM (WINDOWS vs MOBILE)
  // =========================================================================

  Future<void> _inisialisasiWebView() async {
    if (kIsWeb) {
      _tampilan.perbarui(() => _sedangMemuat = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _bukaOverlaySnapWeb();
      });
    } else if (_isWindowsDesktop) {
      await _initWindowsWebView();
    } else if (_isMobile) {
      _initMobileWebView();
    } else {
      _tampilan.perbarui(() => _sedangMemuat = false);
    }
  }

  void _bukaOverlaySnapWeb() {
    if (!kIsWeb) return;
    final token = widget.snapToken.isNotEmpty
        ? widget.snapToken
        : (_pesanan?.snapToken ?? '');
    if (token.isNotEmpty) {
      triggerMidtransSnapPopup(
        token,
        onSuccess: () => _handlePaymentComplete(),
        onPending: () => _periksaStatusTanpaLoading(),
        onError: () => _periksaStatusTanpaLoading(),
        onClose: () => _periksaStatusTanpaLoading(),
      );
    }
  }

  Future<void> _initWindowsWebView() async {
    try {
      final controller = ww.WebviewController();
      await controller.initialize();

      controller.url.listen((url) {
        _periksaUrlRedirect(url);
      });

      controller.loadingState.listen((state) {
        if (!mounted) return;
        if (state == ww.LoadingState.navigationCompleted) {
          _tampilan.perbarui(() => _sedangMemuat = false);
        } else if (state == ww.LoadingState.loading) {
          _tampilan.perbarui(() => _sedangMemuat = true);
        }
      });

      final url = _urlPembayaran;
      if (url.isNotEmpty) {
        await controller.loadUrl(url);
      }

      if (mounted) {
        _tampilan.perbarui(() {
          _windowsController = controller;
          _windowsInisialisasiSukses = true;
          _sedangMemuat = false;
        });
      }
    } catch (e) {
      debugPrint('Galat inisialisasi WebView Windows: $e');
      if (mounted) {
        _tampilan.perbarui(() {
          _windowsInisialisasiSukses = false;
          _sedangMemuat = false;
        });
      }
    }
  }

  void _initMobileWebView() {
    try {
      final controller = wf.WebViewController()
        ..setJavaScriptMode(wf.JavaScriptMode.unrestricted)
        ..setBackgroundColor(AppColors.surface)
        ..setNavigationDelegate(
          wf.NavigationDelegate(
            onPageStarted: (String url) {
              if (mounted) _tampilan.perbarui(() => _sedangMemuat = true);
            },
            onPageFinished: (String url) {
              if (mounted) _tampilan.perbarui(() => _sedangMemuat = false);
            },
            onNavigationRequest: (wf.NavigationRequest request) {
              if (_periksaUrlRedirect(request.url)) {
                return wf.NavigationDecision.prevent;
              }
              return wf.NavigationDecision.navigate;
            },
          ),
        );

      final url = _urlPembayaran;
      if (url.isNotEmpty) {
        controller.loadRequest(Uri.parse(url));
      }

      _tampilan.perbarui(() {
        _mobileController = controller;
        _sedangMemuat = false;
      });
    } catch (_) {
      _tampilan.perbarui(() => _sedangMemuat = false);
    }
  }

  bool _periksaUrlRedirect(String urlRaw) {
    final url = urlRaw.toLowerCase();
    if (url.contains('payment/callback') ||
        url.contains('transaction_status=settlement') ||
        url.contains('transaction_status=capture') ||
        url.contains('order_id=${widget.nomorPesanan.toLowerCase()}')) {
      _handlePaymentComplete();
      return true;
    }
    return false;
  }

  // =========================================================================
  //  MUAT DATA RINCIAN PESANAN DARI API
  // =========================================================================

  Future<void> _muatRincianPesanan() async {
    try {
      final respon = await LayananApi.ambilRincianPesanan(widget.pesananId);
      if (!mounted) return;
      if (respon.berhasil && respon.data != null) {
        final pesananBaru =
            Pesanan.fromJson(respon.data as Map<String, dynamic>);
        _tampilan.perbarui(() => _pesanan = pesananBaru);

        // Jika URL baru tersedia dan controller belum memuatnya, muat sekarang
        final url = _urlPembayaran;
        if (url.isNotEmpty) {
          if (kIsWeb) {
            _bukaOverlaySnapWeb();
          } else if (_isWindowsDesktop &&
              _windowsController != null &&
              _windowsInisialisasiSukses) {
            _windowsController!.loadUrl(url);
          } else if (_isMobile && _mobileController != null) {
            _mobileController!.loadRequest(Uri.parse(url));
          }
        }
      }
    } catch (_) {}
  }

  // =========================================================================
  //  CEK STATUS & SELESAIKAN PEMBAYARAN
  // =========================================================================

  Future<void> _periksaStatusTanpaLoading() async {
    if (!mounted || _sedangMemeriksa) return;
    try {
      final respon = await LayananApi.cekStatusPembayaran(widget.nomorPesanan);
      if (respon.berhasil && respon.data != null) {
        final data = respon.data as Map<String, dynamic>;
        final statusPesanan = data['status_pesanan'] as String? ?? '';
        if (_adalahStatusSelesaiBayar(statusPesanan)) {
          _handlePaymentComplete();
        }
      }
    } catch (_) {}
  }

  Future<void> _periksaStatusManual() async {
    _tampilan.perbarui(() => _sedangMemeriksa = true);
    try {
      final respon = await LayananApi.cekStatusPembayaran(widget.nomorPesanan);
      if (!mounted) return;

      if (respon.berhasil && respon.data != null) {
        final data = respon.data as Map<String, dynamic>;
        final statusPesanan = data['status_pesanan'] as String? ?? '';
        if (_adalahStatusSelesaiBayar(statusPesanan)) {
          _handlePaymentComplete();
          return;
        } else {
          AppToast.tampilkan(
            context,
            pesan:
                'Status: ${statusPesanan.toUpperCase()} — belum ada konfirmasi pembayaran.',
            ikon: Icons.hourglass_empty_rounded,
          );
        }
      } else {
        AppToast.tampilkan(
          context,
          pesan: 'Belum ada notifikasi pembayaran dari Midtrans.',
          ikon: Icons.hourglass_empty_rounded,
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.tampilkan(
          context,
          pesan: 'Gagal mengecek status: $e',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      }
    } finally {
      if (mounted) _tampilan.perbarui(() => _sedangMemeriksa = false);
    }
  }

  bool _adalahStatusSelesaiBayar(String status) {
    return ['menunggu_konfirmasi', 'dibayar', 'diproses', 'dikirim', 'selesai']
        .contains(status.toLowerCase());
  }

  Future<void> _handlePaymentComplete() async {
    // Status 'dibayar' sudah ditetapkan server dari Midtrans; aplikasi tidak
    // boleh menandai lunas sendiri.
    _pengecekanOtomatisTimer?.cancel();
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            HalamanPembayaranBerhasil(pesananId: widget.pesananId),
      ),
    );
  }

  Future<void> _simulasiBayarDev() async {
    _tampilan.perbarui(() => _sedangMemeriksa = true);
    try {
      final respon = await LayananApi.ubahStatusPesanan(
        widget.pesananId,
        'dibayar',
      );
      if (mounted) {
        if (respon.berhasil) {
          AppToast.tampilkan(
            context,
            pesan: 'Simulasi berhasil! Status pesanan kini LUNAS.',
            ikon: Icons.check_circle_rounded,
          );
        }
        await _handlePaymentComplete();
      }
    } catch (e) {
      if (mounted) {
        AppToast.tampilkan(
          context,
          pesan: 'Gagal simulasi: $e',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      }
    } finally {
      if (mounted) _tampilan.perbarui(() => _sedangMemeriksa = false);
    }
  }

  // =========================================================================
  //  MODAL UBAH KE COD (DENGAN ALASAN LENGKAP)
  // =========================================================================

  Future<void> _tampilkanDialogUbahMetode() async {
    final total = _nominalTotal;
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
      'Midtrans mengalami kendala koneksi',
      'Lebih nyaman membayar tunai saat barang tiba',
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
                    // Handle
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
                                'Ubah ke bayar di tempat',
                                style: AppText.h2.copyWith(fontSize: 18),
                              ),
                              const SizedBox(height: AppSpace.s2),
                              Text(
                                'Pembayaran tunai kepada kurir',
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
                              'Anda akan membayar ${formatRupiah(total)} langsung kepada kurir saat barang tiba.',
                              style: AppText.caption.copyWith(height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                    Text('Pilih alasan pengalihan', style: AppText.title),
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

    _tampilan.perbarui(() => _sedangMemprosesAksi = true);
    _pengecekanOtomatisTimer?.cancel();

    try {
      final respon = await LayananApi.fallbackCod(
        pesananId: widget.pesananId,
        alasan: hasil['alasan'] ?? 'Pengguna memilih COD dari Midtrans Snap',
      );

      if (!mounted) return;
      _tampilan.perbarui(() => _sedangMemprosesAksi = false);

      if (respon.berhasil) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HalamanKonfirmasiCod(
              pesananId: widget.pesananId,
              dataPesananAwal: respon.data as Map<String, dynamic>?,
            ),
          ),
        );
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
        _tampilan.perbarui(() => _sedangMemprosesAksi = false);
        AppToast.tampilkan(
          context,
          pesan: 'Gagal mengganti ke COD: $e',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      }
    }
  }

  // =========================================================================
  //  DIALOG BATALKAN PESANAN
  // =========================================================================

  Future<void> _tampilkanDialogBatalkan() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.panelAll,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.danger,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Text('Batalkan pesanan?', style: AppText.h2.copyWith(fontSize: 17)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s16),
              Text(
                'Pesanan Anda akan dibatalkan dan seluruh stok produk dikembalikan ke katalog toko.',
                style: AppText.body.copyWith(height: 1.5),
              ),
              const SizedBox(height: AppSpace.s12),
              Container(
                padding: const EdgeInsets.all(AppSpace.s12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.06),
                  borderRadius: AppRadius.cardAll,
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: Text(
                        'Nomor: ${widget.nomorPesanan}',
                        style: AppText.caption.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s24),
              SecondaryPillButton(
                label: 'Kembali',
                onPressed: () => Navigator.pop(ctx, false),
              ),
              const SizedBox(height: AppSpace.s8),
              _TombolBahaya(
                label: 'Ya, batalkan',
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    );

    if (konfirmasi != true || !mounted) return;

    _tampilan.perbarui(() => _sedangMemprosesAksi = true);
    _pengecekanOtomatisTimer?.cancel();

    try {
      final respon = await LayananApi.ubahStatusPesanan(
        widget.pesananId,
        'dibatalkan',
      );

      if (!mounted) return;
      _tampilan.perbarui(() => _sedangMemprosesAksi = false);

      if (respon.berhasil) {
        AppToast.tampilkan(
          context,
          pesan: 'Pesanan ${widget.nomorPesanan} berhasil dibatalkan.',
          ikon: Icons.check_circle_rounded,
        );
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) Navigator.pop(context);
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
        _tampilan.perbarui(() => _sedangMemprosesAksi = false);
        AppToast.tampilkan(
          context,
          pesan: 'Gagal membatalkan pesanan: $e',
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      }
    }
  }

  void _konfirmasiTutup() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.panelAll,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tinggalkan pembayaran?', style: AppText.h2.copyWith(fontSize: 17)),
              const SizedBox(height: AppSpace.s12),
              Text(
                'Pesanan Anda tetap tersimpan. Anda dapat menyelesaikan pembayaran kapan saja dari menu Pesanan Saya.',
                style: AppText.body.copyWith(height: 1.5),
              ),
              const SizedBox(height: AppSpace.s24),
              PrimaryPillButton(
                label: 'Lanjutkan bayar',
                onPressed: () => Navigator.pop(ctx),
              ),
              const SizedBox(height: AppSpace.s8),
              SecondaryPillButton(
                label: 'Keluar',
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _salinLink() {
    final url = _urlPembayaran;
    if (url.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: url));
      AppToast.tampilkan(
        context,
        pesan: 'Link Midtrans disalin.',
        ikon: Icons.copy_rounded,
      );
    }
  }

  void _bukaDiBrowserDefault() {
    final url = _urlPembayaran;
    if (url.isEmpty) return;
    try {
      if (!kIsWeb) {
        if (Platform.isWindows) {
          Process.run('cmd', ['/c', 'start', '', url]);
        } else if (Platform.isMacOS) {
          Process.run('open', [url]);
        } else if (Platform.isLinux) {
          Process.run('xdg-open', [url]);
        }
      }
      AppToast.tampilkan(
        context,
        pesan: 'Membuka Midtrans di browser…',
        ikon: Icons.open_in_browser_rounded,
      );
    } catch (_) {}
  }

  // =========================================================================
  //  BUILD UTAMA (HEADER + FRAME BROWSER TENGAH + FOOTER)
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          tint: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.background, AppColors.surface],
          ),
          header: HeaderNavigasi(
            judul: 'Pembayaran Midtrans',
            onKembali: _konfirmasiTutup,
            aksiKanan: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleIconButton(
                  ikon: _sedangMemeriksa
                      ? Icons.hourglass_empty_rounded
                      : Icons.refresh_rounded,
                  tooltip: 'Cek status pembayaran',
                  onTap: _sedangMemeriksa ? null : _periksaStatusManual,
                ),
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.onSurface,
                    size: 22,
                  ),
                  tooltip: 'Opsi pembayaran',
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.cardAll,
                  ),
                  onSelected: (val) {
                    if (val == 'overlay') _bukaOverlaySnapWeb();
                    if (val == 'browser') _bukaDiBrowserDefault();
                    if (val == 'salin') _salinLink();
                    if (val == 'cod') _tampilkanDialogUbahMetode();
                    if (val == 'batal') _tampilkanDialogBatalkan();
                  },
                  itemBuilder: (ctx) => [
                    if (kIsWeb)
                      const PopupMenuItem(
                        value: 'overlay',
                        child: Text('Buka overlay Midtrans'),
                      ),
                    const PopupMenuItem(
                      value: 'browser',
                      child: Text('Buka di browser luar'),
                    ),
                    const PopupMenuItem(
                      value: 'salin',
                      child: Text('Salin tautan Midtrans'),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'cod',
                      child: Text('Ubah ke COD'),
                    ),
                    const PopupMenuItem(
                      value: 'batal',
                      child: Text(
                        'Batalkan pesanan',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: _bangunFrameBrowserTengah(),
          bottomPanel: _bangunPanelBawah(),
        );
      },
    );
  }

  // =========================================================================
  //  FRAME TENGAH: BROWSER / WEBVIEW RESMI MIDTRANS SNAP
  // =========================================================================

  Widget _bangunFrameBrowserTengah() {
    // A. Web Platform (Chrome / Edge / Firefox)
    if (kIsWeb) {
      final url = _urlPembayaran;
      if (url.isNotEmpty) {
        return Stack(
          children: [
            buildMidtransWebFrame(
              url,
              onLoaded: () {
                if (mounted) _tampilan.perbarui(() => _sedangMemuat = false);
              },
            ),
            if (_sedangMemuat)
              Container(
                color: AppColors.surface,
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                      SizedBox(height: AppSpace.s16),
                      Text(
                        'Memuat gateway Midtrans…',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      }
      return _bangunFallbackGateway();
    }

    // B. Windows Desktop dengan WebView2 aktif
    if (_isWindowsDesktop) {
      if (_windowsController != null && _windowsInisialisasiSukses) {
        return Stack(
          children: [
            ww.Webview(
              _windowsController!,
              permissionRequested: (url, permissionKind, isUserInitiated) =>
                  Future.value(ww.WebviewPermissionDecision.allow),
            ),
            if (_sedangMemuat)
              Container(
                color: AppColors.surface,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
          ],
        );
      }
      return _bangunFallbackGateway();
    }

    // C. Mobile (Android & iOS)
    if (_isMobile) {
      if (_mobileController != null) {
        return Stack(
          children: [
            wf.WebViewWidget(controller: _mobileController!),
            if (_sedangMemuat)
              Container(
                color: AppColors.surface,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
          ],
        );
      }
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
    }

    // Fallback umum
    return _bangunFallbackGateway();
  }

  /// Fallback jika WebView native belum siap: kartu gateway + buka browser.
  Widget _bangunFallbackGateway() {
    return ListView(
      padding: const EdgeInsets.all(AppSpace.layar),
      children: [
        SoftCard(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.payment_rounded,
                  color: AppColors.onSurface,
                  size: 30,
                ),
              ),
              const SizedBox(height: AppSpace.s16),
              Text(
                'Gateway Midtrans',
                style: AppText.h2.copyWith(fontSize: 18),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                'Buka antarmuka resmi Midtrans Snap untuk memilih QRIS, Virtual Account, atau Kartu Kredit.',
                textAlign: TextAlign.center,
                style: AppText.body,
              ),
              const SizedBox(height: AppSpace.s20),
              PrimaryPillButton(
                label: 'Buka di browser',
                ikonAkhir: Icons.open_in_browser_rounded,
                onPressed: _bukaDiBrowserDefault,
              ),
              const SizedBox(height: AppSpace.s8),
              SecondaryPillButton(
                label: 'Salin tautan',
                ikon: Icons.copy_rounded,
                onPressed: _salinLink,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        SoftCard(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.tips_and_updates_outlined,
                    size: 18,
                    color: AppColors.onSurface,
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Text(
                    'Cara uji di simulator',
                    style: AppText.title.copyWith(fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s12),
              Text(
                '1. Buka gateway Midtrans di browser.\n'
                '2. Pilih saluran (misal Virtual Account BCA atau QRIS).\n'
                '3. Salin nomor VA yang diberikan.\n'
                '4. Bayar lewat simulator.sandbox.midtrans.com.\n'
                '5. Aplikasi otomatis mendeteksi status LUNAS.',
                style: AppText.caption.copyWith(height: 1.6),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================================
  //  FOOTER: TOMBOL KONTROL
  // =========================================================================

  Widget _bangunPanelBawah() {
    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.nomorPesanan, style: AppText.label),
                  const SizedBox(height: 2),
                  Text(
                    formatRupiah(_nominalTotal),
                    style: AppText.priceSmall,
                  ),
                ],
              ),
              Flexible(
                child: Text(
                  _sedangMemeriksa
                      ? 'Memeriksa status…'
                      : 'Cek status otomatis tiap 4 detik',
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
          PrimaryPillButton(
            label: _sedangMemeriksa ? 'Memeriksa…' : 'Cek status pembayaran',
            loading: _sedangMemeriksa,
            ikonAkhir: Icons.verified_rounded,
            onPressed: _sedangMemeriksa ? null : _periksaStatusManual,
          ),
          if (_nominalTotal <= 2500000 || kDebugMode || Konstan.modeUts) ...[
            const SizedBox(height: AppSpace.s8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_nominalTotal <= 2500000)
                  _AksiTeksPanel(
                    label: 'Ubah ke COD',
                    onTap: _sedangMemprosesAksi
                        ? null
                        : _tampilkanDialogUbahMetode,
                  ),
                if (_nominalTotal <= 2500000 &&
                    (kDebugMode || Konstan.modeUts))
                  _titikPemisah(),
                if (kDebugMode || Konstan.modeUts)
                  _AksiTeksPanel(
                    label: 'Simulasi dev',
                    onTap:
                        _sedangMemeriksa ? null : _simulasiBayarDev,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Tombol teks kecil untuk aksi sekunder di panel bawah pembayaran.
class _AksiTeksPanel extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _AksiTeksPanel({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final aktif = onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s12,
          vertical: AppSpace.s8,
        ),
        child: Text(
          label,
          style: AppText.caption.copyWith(
            color: aktif ? AppColors.onSurface : AppColors.onSurfaceMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

Widget _titikPemisah() {
  return Container(
    width: 1,
    height: 12,
    margin: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
    color: AppColors.divider,
  );
}

/// Tombol pill latar danger untuk aksi destruktif.
class _TombolBahaya extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _TombolBahaya({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.cta,
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: AppRadius.pillAll,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.pillAll,
          onTap: onPressed,
          child: Center(
            child: Text(
              label,
              style: AppText.title.copyWith(color: AppColors.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
