import 'dart:io' show Platform, Process;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kDebugMode, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart' as wf;
import 'package:webview_windows/webview_windows.dart' as ww;

import '../../../constants.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../data/pembayaran_repository_impl.dart';
import '../domain/aturan_midtrans.dart';
import '../domain/pembayaran_repository.dart';
import '../domain/usecases/alihkan_pembayaran_ke_cod.dart';
import '../domain/usecases/batalkan_pesanan_bayar.dart';
import '../domain/usecases/cek_status_pembayaran.dart';
import '../domain/usecases/muat_pesanan_pembayaran.dart';
import '../domain/usecases/simulasi_bayar.dart';
import 'halaman_konfirmasi_cod.dart';
import 'halaman_pembayaran_berhasil.dart';
import 'lembar_ubah_ke_cod.dart';
import 'midtrans_web_helper.dart';
import 'pembayaran_midtrans_controller.dart';
import 'pesan_aksi.dart';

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

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final PembayaranRepository repositori;

  const HalamanPembayaran({
    super.key,
    required this.pesananId,
    required this.snapToken,
    required this.nomorPesanan,
    this.redirectUrl,
    this.qrUrl,
    this.qrString,
    this.total,
    this.repositori = const PembayaranRepositoryImpl(),
  });

  @override
  State<HalamanPembayaran> createState() => _HalamanPembayaranState();
}

class _HalamanPembayaranState extends State<HalamanPembayaran> {
  late final PembayaranMidtransController _c = PembayaranMidtransController(
    pesananId: widget.pesananId,
    snapToken: widget.snapToken,
    nomorPesanan: widget.nomorPesanan,
    redirectUrl: widget.redirectUrl,
    total: widget.total,
    muat: MuatPesananPembayaran(widget.repositori),
    cekStatus: CekStatusPembayaran(widget.repositori),
    simulasi: SimulasiBayar(widget.repositori),
    batalkan: BatalkanPesananBayar(widget.repositori),
    alihkan: AlihkanPembayaranKeCod(widget.repositori),
    basisRedirect: () => Konstan.midtransRedirectBase,
    saatSelesaiBayar: _saatSelesaiBayar,
    saatPesan: _tampilkanPesan,
    saatKonfirmasiCod: _saatKonfirmasiCod,
    saatDibatalkan: () => Navigator.pop(context),
    saatPesananDimuat: _muatUlangUrl,
  );

  // Mobile Controller (Android/iOS); null sampai siap.
  final ValueNotifier<wf.WebViewController?> _mobileController =
      ValueNotifier<wf.WebViewController?>(null);

  // Windows Controller (Windows Desktop); hanya terisi bila inisialisasi sukses.
  final ValueNotifier<ww.WebviewController?> _windowsController =
      ValueNotifier<ww.WebviewController?>(null);

  bool get _isWindowsDesktop => !kIsWeb && Platform.isWindows;

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _c.muatPesanan();
    _inisialisasiWebView();
    _c.mulaiPolling();
  }

  @override
  void dispose() {
    _c.dispose();
    if (_isWindowsDesktop) {
      _windowsController.value?.dispose();
    }
    _mobileController.dispose();
    _windowsController.dispose();
    super.dispose();
  }

  // =========================================================================
  //  CALLBACK DARI CONTROLLER
  // =========================================================================

  void _saatSelesaiBayar() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => HalamanPembayaranBerhasil(
          pesananId: widget.pesananId,
          repositori: widget.repositori,
        ),
      ),
    );
  }

  void _saatKonfirmasiCod(Map<String, dynamic>? data) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => HalamanKonfirmasiCod(
          pesananId: widget.pesananId,
          dataPesananAwal: data,
          repositori: widget.repositori,
        ),
      ),
    );
  }

  void _tampilkanPesan(PesanAksi aksi) {
    switch (aksi.jenis) {
      case JenisPesanAksi.menunggu:
        AppToast.tampilkan(
          context,
          pesan: aksi.pesan,
          ikon: Icons.hourglass_empty_rounded,
        );
      case JenisPesanAksi.galat:
        AppToast.tampilkan(
          context,
          pesan: aksi.pesan,
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      case JenisPesanAksi.sukses:
        AppToast.tampilkan(
          context,
          pesan: aksi.pesan,
          ikon: Icons.check_circle_rounded,
        );
      case JenisPesanAksi.info:
        AppToast.tampilkan(
          context,
          pesan: aksi.pesan,
          ikon: Icons.info_outline_rounded,
        );
    }
  }

  // =========================================================================
  //  INISIALISASI WEBVIEW SESUAI PLATFORM (WINDOWS vs MOBILE)
  // =========================================================================

  Future<void> _inisialisasiWebView() async {
    if (kIsWeb) {
      _c.setSedangMemuat(false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _bukaOverlaySnapWeb();
      });
    } else if (_isWindowsDesktop) {
      await _initWindowsWebView();
    } else if (_isMobile) {
      _initMobileWebView();
    } else {
      _c.setSedangMemuat(false);
    }
  }

  void _bukaOverlaySnapWeb() {
    if (!kIsWeb) return;
    final token = _c.tokenEfektif;
    if (token.isNotEmpty) {
      triggerMidtransSnapPopup(
        token,
        onSuccess: () => _c.tandaiSelesaiBayar(),
        onPending: () => _c.periksaStatusTanpaLoading(),
        onError: () => _c.periksaStatusTanpaLoading(),
        onClose: () => _c.periksaStatusTanpaLoading(),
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
          _c.setSedangMemuat(false);
        } else if (state == ww.LoadingState.loading) {
          _c.setSedangMemuat(true);
        }
      });

      final url = _c.urlPembayaran;
      if (url.isNotEmpty) {
        await controller.loadUrl(url);
      }

      if (mounted) {
        _windowsController.value = controller;
        _c.setSedangMemuat(false);
      }
    } catch (e) {
      debugPrint('Galat inisialisasi WebView Windows: $e');
      if (mounted) {
        _c.setSedangMemuat(false);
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
              if (mounted) _c.setSedangMemuat(true);
            },
            onPageFinished: (String url) {
              if (mounted) _c.setSedangMemuat(false);
            },
            onNavigationRequest: (wf.NavigationRequest request) {
              if (_periksaUrlRedirect(request.url)) {
                return wf.NavigationDecision.prevent;
              }
              return wf.NavigationDecision.navigate;
            },
          ),
        );

      final url = _c.urlPembayaran;
      if (url.isNotEmpty) {
        controller.loadRequest(Uri.parse(url));
      }

      _mobileController.value = controller;
      _c.setSedangMemuat(false);
    } catch (_) {
      _c.setSedangMemuat(false);
    }
  }

  bool _periksaUrlRedirect(String urlRaw) {
    if (AturanMidtrans.urlPembayaranSelesai(urlRaw, widget.nomorPesanan)) {
      _c.tandaiSelesaiBayar();
      return true;
    }
    return false;
  }

  /// Jika URL baru tersedia (setelah rincian pesanan termuat) dan controller
  /// WebView sudah ada, muat URL itu sekarang.
  void _muatUlangUrl() {
    final url = _c.urlPembayaran;
    if (url.isNotEmpty) {
      if (kIsWeb) {
        _bukaOverlaySnapWeb();
      } else if (_isWindowsDesktop && _windowsController.value != null) {
        _windowsController.value!.loadUrl(url);
      } else if (_isMobile && _mobileController.value != null) {
        _mobileController.value!.loadRequest(Uri.parse(url));
      }
    }
  }

  // =========================================================================
  //  MODAL UBAH KE COD (DENGAN ALASAN LENGKAP)
  // =========================================================================

  Future<void> _tampilkanDialogUbahMetode() async {
    final total = _c.nominalTotal;
    if (!_c.codDiizinkan) {
      AppToast.tampilkan(
        context,
        pesan:
            'COD hanya tersedia untuk pesanan maksimal ${formatRupiah(AturanMidtrans.batasCod)}.',
        ikon: Icons.info_outline_rounded,
      );
      return;
    }

    final alasan = await tampilkanLembarUbahKeCod(context, total);

    if (alasan == null || !mounted) return;

    await _c.alihkanKeCod(alasan);
  }

  // =========================================================================
  //  DIALOG BATALKAN PESANAN
  // =========================================================================

  Future<void> _tampilkanDialogBatalkan() async {
    final konfirmasi = await showDialog<bool>(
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
                    child: Text(
                      'Batalkan pesanan?',
                      style: AppText.h2.copyWith(fontSize: 17),
                    ),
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

    await _c.batalkanPesanan();
  }

  void _konfirmasiTutup() {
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
                'Tinggalkan pembayaran?',
                style: AppText.h2.copyWith(fontSize: 17),
              ),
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
    final url = _c.urlPembayaran;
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
    final url = _c.urlPembayaran;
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
      listenable: Listenable.merge([_c, _mobileController, _windowsController]),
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
                  ikon: _c.sedangMemeriksa
                      ? Icons.hourglass_empty_rounded
                      : Icons.refresh_rounded,
                  tooltip: 'Cek status pembayaran',
                  onTap: _c.sedangMemeriksa ? null : _c.periksaStatusManual,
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
      final url = _c.urlPembayaran;
      if (url.isNotEmpty) {
        return Stack(
          children: [
            buildMidtransWebFrame(
              url,
              onLoaded: () {
                if (mounted) _c.setSedangMemuat(false);
              },
            ),
            if (_c.sedangMemuat)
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
      if (_windowsController.value != null) {
        return Stack(
          children: [
            ww.Webview(
              _windowsController.value!,
              permissionRequested: (url, permissionKind, isUserInitiated) =>
                  Future.value(ww.WebviewPermissionDecision.allow),
            ),
            if (_c.sedangMemuat)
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
      if (_mobileController.value != null) {
        return Stack(
          children: [
            wf.WebViewWidget(controller: _mobileController.value!),
            if (_c.sedangMemuat)
              Container(
                color: AppColors.surface,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
          ],
        );
      }
      return const Center(child: CircularProgressIndicator(strokeWidth: 2.5));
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
                    formatRupiah(_c.nominalTotal),
                    style: AppText.priceSmall,
                  ),
                ],
              ),
              Flexible(
                child: Text(
                  _c.sedangMemeriksa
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
            label: _c.sedangMemeriksa ? 'Memeriksa…' : 'Cek status pembayaran',
            loading: _c.sedangMemeriksa,
            ikonAkhir: Icons.verified_rounded,
            onPressed: _c.sedangMemeriksa ? null : _c.periksaStatusManual,
          ),
          if (_c.nominalTotal <= 2500000 || kDebugMode || Konstan.modeUts) ...[
            const SizedBox(height: AppSpace.s8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_c.nominalTotal <= 2500000)
                  _AksiTeksPanel(
                    label: 'Ubah ke COD',
                    onTap: _c.sedangMemprosesAksi
                        ? null
                        : _tampilkanDialogUbahMetode,
                  ),
                if (_c.nominalTotal <= 2500000 &&
                    (kDebugMode || Konstan.modeUts))
                  _titikPemisah(),
                if (kDebugMode || Konstan.modeUts)
                  _AksiTeksPanel(
                    label: 'Simulasi dev',
                    onTap: _c.sedangMemeriksa ? null : _c.simulasiBayarDev,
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
