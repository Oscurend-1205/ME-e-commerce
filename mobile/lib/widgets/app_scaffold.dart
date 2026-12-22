import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import 'circle_icon_button.dart';

/// Kerangka setiap layar (design_mobile.md §5):
/// Scaffold transparan → gradient tint → SafeArea → header 56 + body + panel aksi.
class AppScaffold extends StatelessWidget {
  /// Widget header (§5 varian Brand / Navigasi / Hero).
  final Widget? header;

  /// Isi body. Default dibungkus padding horizontal [AppSpace.layar].
  final Widget body;

  /// Panel aksi bawah yang menempel di bawah (radius 28, bayangan lift).
  final Widget? bottomPanel;

  /// Padding body; default horizontal layar 20.
  final EdgeInsetsGeometry bodyPadding;

  /// Padding horizontal header; default [AppSpace.layar].
  final double headerPadding;

  /// Padding horizontal panel aksi bawah; default [AppSpace.s20].
  final double panelPadding;

  /// true bila panel aksi harus edge-to-edge tanpa padding (untuk checkout).
  final bool panelEdgeToEdge;

  /// Gradient latar; default tint netral ME (#FAFAFA → #FFFFFF).
  final Gradient? tint;

  /// true bila ada bottom nav melayang (jarak konten ke nav 96 sudah
  /// termasuk di dalam bodyPadding bawah default).
  final bool adaBottomNav;

  const AppScaffold({
    super.key,
    this.header,
    required this.body,
    this.bottomPanel,
    this.bodyPadding = const EdgeInsets.symmetric(horizontal: AppSpace.layar),
    this.headerPadding = AppSpace.layar,
    this.panelPadding = AppSpace.s20,
    this.panelEdgeToEdge = false,
    this.tint,
    this.adaBottomNav = false,
  });

  @override
  Widget build(BuildContext context) {
    // Untuk panel edge-to-edge, panel ditaruh di dalam body agar benar-benar
    // tanpa padding sistem (bottomNavigationBar selalu punya padding default).
    if (panelEdgeToEdge && bottomPanel != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Container(
          decoration: BoxDecoration(gradient: tint ?? _tintNetral),
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (header != null)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: headerPadding),
                    child: SizedBox(height: AppSize.header, child: header),
                  ),
                Expanded(
                  child: Padding(
                    padding: bodyPadding,
                    child: body,
                  ),
                ),
                bottomPanel!,
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      // Bila ada panel aksi, body berhenti di atas panel agar konten
      // tidak pernah tertutup (extendBody hanya untuk layar tanpa panel).
      extendBody: bottomPanel == null,
      body: Container(
        decoration: BoxDecoration(gradient: tint ?? _tintNetral),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: headerPadding),
                  child: SizedBox(height: AppSize.header, child: header),
                ),
              Expanded(
                child: Padding(
                  padding: bodyPadding.add(
                    EdgeInsets.only(
                      bottom: adaBottomNav ? AppSpace.bawah : AppSpace.s24,
                    ),
                  ),
                  child: body,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: bottomPanel == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  panelPadding,
                  0,
                  panelPadding,
                  AppSpace.s12,
                ),
                child: SizedBox(width: double.infinity, child: bottomPanel!),
              ),
            ),
    );
  }

  static const Gradient _tintNetral = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.background, AppColors.surface],
  );
}

/// Header varian **Brand** (§5): logo `assets/images/logo.png` + judul opsional
/// di kiri, tombol aksi di kanan. Untuk layar tingkat atas.
class HeaderBrand extends StatelessWidget {
  final String? judul;
  final List<Widget> aksi;
  final VoidCallback? onLogoTap;

  const HeaderBrand({
    super.key,
    this.judul,
    this.aksi = const [],
    this.onLogoTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onLogoTap,
          child: Image.asset(
            'assets/images/logo.png',
            height: 30,
            fit: BoxFit.contain,
            semanticLabel: 'ME',
          ),
        ),
        if (judul != null) ...[
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Text(
              judul!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.h2,
            ),
          ),
        ] else
          const Spacer(),
        ...aksi,
      ],
    );
  }
}

/// Header varian **Navigasi** (§5): tombol back lingkaran kiri, judul di
/// tengah, satu tombol lingkaran kanan. Untuk layar detail.
class HeaderNavigasi extends StatelessWidget {
  final String judul;
  final Widget? aksiKanan;
  final VoidCallback? onKembali;

  const HeaderNavigasi({
    super.key,
    required this.judul,
    this.aksiKanan,
    this.onKembali,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CircleIconButton(
            ikon: Icons.arrow_back_rounded,
            tooltip: 'Kembali',
            onTap: onKembali,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSize.headerButton + AppSpace.s8,
          ),
          child: Text(
            judul,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.title,
          ),
        ),
        if (aksiKanan != null)
          Align(alignment: Alignment.centerRight, child: aksiKanan!),
      ],
    );
  }
}

/// Section judul dengan aksi opsional di kanan (§5 Body).
class JudulSection extends StatelessWidget {
  final String judul;
  final String? aksi;
  final VoidCallback? onAksi;

  const JudulSection({super.key, required this.judul, this.aksi, this.onAksi});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            judul,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.title,
          ),
        ),
        if (aksi != null)
          GestureDetector(
            onTap: onAksi,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s8,
                vertical: AppSpace.s4,
              ),
              child: Text(
                aksi!,
                maxLines: 1,
                overflow: TextOverflow.visible,
                textAlign: TextAlign.right,
                style: AppText.caption,
              ),
            ),
          ),
      ],
    );
  }
}
