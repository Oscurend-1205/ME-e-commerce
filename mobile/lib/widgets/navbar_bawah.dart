import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'foto_dummy.dart';
import '../motion/motion.dart';
import '../services/state_pengguna.dart';
import '../theme.dart';

/// Navigasi bawah dengan item terpilih yang "menyembul" keluar dari garis atas bar.
///
/// Dipasang sebagai lapisan di atas isi halaman (bukan `bottomNavigationBar`),
/// karena area di luar batas widget tidak menerima sentuhan di Flutter. Bagian
/// transparan di atas bar tidak menyerap sentuhan, sehingga isi halaman di
/// bawahnya tetap bisa ditekan. Pemakai wajib menyisakan [tinggiBar] + inset
/// bawah sebagai padding isi halaman.
class NavbarBawah extends StatelessWidget {
  final int indeksAktif;
  final ValueChanged<int> onPilih;

  const NavbarBawah({
    super.key,
    required this.indeksAktif,
    required this.onPilih,
  });

  /// Tinggi bar putih (di luar inset gestur sistem).
  static const double tinggiBar = 64;

  /// Tinggi area transparan di atas bar tempat gelembung menyembul.
  static const double tonjol = 24;

  static const _daftarItem = <_ItemNav>[
    _ItemNav(Icons.home, Icons.home_outlined, 'BERANDA'),
    _ItemNav(Icons.explore, Icons.explore_outlined, 'JELAJAH'),
    _ItemNav(Icons.receipt_long, Icons.receipt_long_outlined, 'PESANAN'),
    _ItemNav(Icons.person, Icons.person_outline, 'AKUN', pakaiAvatar: true),
  ];

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: 1.15),
      ),
      child: SizedBox(
        height: tinggiBar + tonjol + inset,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Latar bar (di bawah area tonjol).
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: tinggiBar + inset,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: TemaAplikasi.surfaceWhite,
                  border: Border(
                    top: BorderSide(color: TemaAplikasi.borderGray, width: 0.8),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 14,
                      offset: Offset(0, -3),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: tinggiBar + tonjol,
              child: Row(
                children: [
                  for (var i = 0; i < _daftarItem.length; i++)
                    Expanded(
                      child: _TabNav(
                        item: _daftarItem[i],
                        aktif: i == indeksAktif,
                        onTap: () {
                          if (i != indeksAktif) HapticFeedback.selectionClick();
                          onPilih(i);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemNav {
  final IconData ikonAktif;
  final IconData ikonTidakAktif;
  final String label;
  final bool pakaiAvatar;

  const _ItemNav(
    this.ikonAktif,
    this.ikonTidakAktif,
    this.label, {
    this.pakaiAvatar = false,
  });
}

class _TabNav extends StatelessWidget {
  static const double _garis = 56; // diameter gelembung
  static const double _tinggiTotal = NavbarBawah.tinggiBar + NavbarBawah.tonjol;

  final _ItemNav item;
  final bool aktif;
  final VoidCallback onTap;

  const _TabNav({required this.item, required this.aktif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final durasi = Motion.of(context).scaled(const Duration(milliseconds: 320));

    return Semantics(
      button: true,
      selected: aktif,
      label: item.label,
      excludeSemantics: true,
      child: SizedBox(
        height: _tinggiTotal,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Zona bar yang bisa ditekan (hanya bagian putih, bukan area tonjol).
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: NavbarBawah.tinggiBar,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // Ikon tidak aktif: memudar saat gelembung muncul.
                    Positioned(
                      top: 12,
                      child: AnimatedOpacity(
                        duration: durasi,
                        opacity: aktif ? 0 : 1,
                        child: _bangunIkon(
                          ukuran: 24,
                          warna: TemaAplikasi.mutedGray,
                          cincin: TemaAplikasi.mutedGray,
                          latar: TemaAplikasi.primary,
                          teksAvatar: TemaAplikasi.onPrimary,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 9,
                      left: 2,
                      right: 2,
                      child: AnimatedDefaultTextStyle(
                        duration: durasi,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.2,
                          letterSpacing: 1.2,
                          fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                          color: aktif
                              ? TemaAplikasi.primary
                              : TemaAplikasi.mutedGray,
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Gelembung: menyembul ~24 px di atas garis bar.
            Positioned(
              top: 2,
              child: IgnorePointer(
                ignoring: !aktif,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: AnimatedSlide(
                    duration: durasi,
                    curve: Curves.easeOutBack,
                    offset: aktif ? Offset.zero : const Offset(0, 0.55),
                    child: AnimatedScale(
                      duration: durasi,
                      curve: Curves.easeOutBack,
                      scale: aktif ? 1 : 0.4,
                      child: AnimatedOpacity(
                        duration: durasi,
                        curve: Curves.easeOut,
                        opacity: aktif ? 1 : 0,
                        child: Container(
                          width: _garis,
                          height: _garis,
                          alignment: Alignment.center,
                          // Cakram putih yang "timbul" dari bar: tanpa latar hitam.
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: TemaAplikasi.surfaceWhite,
                            border: Border.all(
                              color: TemaAplikasi.borderGray,
                              width: 0.8,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1F000000),
                                blurRadius: 14,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: _bangunIkon(
                            ukuran: 26,
                            aktif: true,
                            warna: TemaAplikasi.primary,
                            cincin: TemaAplikasi.primary,
                            latar: TemaAplikasi.primary,
                            teksAvatar: TemaAplikasi.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bangunIkon({
    required double ukuran,
    required Color warna,
    required Color cincin,
    required Color latar,
    required Color teksAvatar,
    bool aktif = false,
  }) {
    final ikon = aktif ? item.ikonAktif : item.ikonTidakAktif;
    if (!item.pakaiAvatar) return Icon(ikon, size: ukuran, color: warna);

    // Foto profil menggantikan ikon bila sudah login; ikon biasa bila belum.
    return ValueListenableBuilder<bool>(
      valueListenable: StatePengguna.isLoggedInNotifier,
      builder: (context, login, _) {
        if (!login) return Icon(ikon, size: ukuran, color: warna);
        final d = ukuran - 2;
        return Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: cincin, width: 1.4),
          ),
          clipBehavior: Clip.antiAlias,
          child: ValueListenableBuilder<String>(
            valueListenable: StatePengguna.fotoProfilNotifier,
            // Lewat cache disk agar foto profil tetap tampil saat offline.
            builder: (context, foto, _) => FotoDummy.bangunGambar(
              url: foto,
              fit: BoxFit.cover,
              fallbackWidget: Container(
                color: latar,
                alignment: Alignment.center,
                child: Text(
                  StatePengguna.namaUserNotifier.value.isNotEmpty
                      ? StatePengguna.namaUserNotifier.value[0].toUpperCase()
                      : 'M',
                  style: TextStyle(
                    color: teksAvatar,
                    fontSize: d * 0.5,
                    fontWeight: FontWeight.bold,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
