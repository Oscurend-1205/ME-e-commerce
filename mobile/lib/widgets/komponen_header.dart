import 'package:material_ui/material_ui.dart';

import '../fitur/akun/presentation/halaman_akun.dart';
import '../fitur/chat/presentation/halaman_chat.dart';
import '../fitur/auth/presentation/halaman_login.dart';
import '../fitur/keranjang/presentation/halaman_keranjang.dart';
import '../fitur/notifikasi/presentation/halaman_notifikasi.dart';
import '../services/state_chat.dart';
import '../services/state_notifikasi.dart';
import '../services/state_pengguna.dart';
import '../theme.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import 'circle_icon_button.dart';
import 'foto_dummy.dart';

/// Helper Routing Universal untuk seluruh Header di aplikasi ME Atelier
class NavigasiUniversal {
  /// Routing ke Beranda (Root / Tab 0)
  static void keBeranda(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  /// Routing ke Halaman Profil / Akun
  static Future<void> keProfil(BuildContext context) async {
    // Jika sudah di HalamanAkun, tidak perlu push ulang
    final route = ModalRoute.of(context);
    if (route != null && route.settings.name == '/akun') return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/akun'),
        builder: (context) => const HalamanAkun(),
      ),
    );
  }

  /// Routing ke Halaman Tas Belanja (Keranjang)
  static Future<void> keKeranjang(BuildContext context) async {
    // Jika sudah di HalamanKeranjang, tidak perlu push ulang
    final route = ModalRoute.of(context);
    if (route != null && route.settings.name == '/keranjang') return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/keranjang'),
        builder: (context) => const HalamanKeranjang(),
      ),
    );
    // Refresh jumlah keranjang setelah kembali
    StatePengguna.sinkronkanKeranjang();
  }

  /// Routing ke Fitur Pencarian
  static void kePencarian(
    BuildContext context, {
    VoidCallback? onAktifkanPencarian,
  }) {
    if (onAktifkanPencarian != null) {
      onAktifkanPencarian();
    } else {
      // Jika berada di luar beranda, kembali ke halaman pertama
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  /// Routing Kembali / Back universal
  static void kembali(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      keBeranda(context);
    }
  }
}

/// Widget Avatar Profil Reaktif di Header
/// Selalu menampilkan foto terbaru dari StatePengguna dan routing universal ke HalamanAkun
class AvatarHeaderUser extends StatelessWidget {
  final double size;
  final VoidCallback? onTap;

  const AvatarHeaderUser({super.key, this.size = 32, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: StatePengguna.isLoggedInNotifier,
      builder: (context, isLoggedIn, _) {
        if (!isLoggedIn) {
          return TombolIkonHeader(
            ikon: Icons.person_outline_rounded,
            tooltip: 'Masuk / Akun',
            warnaIkon: TemaAplikasi.primary,
            onTap: onTap ?? () => NavigasiUniversal.keProfil(context),
          );
        }

        return SizedBox(
          width: AppSize.headerButton,
          height: AppSize.headerButton,
          child: Center(
            child: InkWell(
              onTap: onTap ?? () => NavigasiUniversal.keProfil(context),
              borderRadius: BorderRadius.circular(size / 2),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: TemaAplikasi.borderGray,
                    width: 0.8,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ValueListenableBuilder<String>(
                  valueListenable: StatePengguna.fotoProfilNotifier,
                  builder: (context, fotoUrl, _) {
                    return FotoDummy.bangunGambar(
                      url: fotoUrl,
                      fit: BoxFit.cover,
                      fallbackWidget: Container(
                        color: TemaAplikasi.primary,
                        child: Center(
                          child: Text(
                            StatePengguna.namaUserNotifier.value.isNotEmpty
                                ? StatePengguna.namaUserNotifier.value[0]
                                      .toUpperCase()
                                : 'C',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: size * 0.4,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Widget Tombol Tas Belanja Reaktif di Header dengan Counter Badge
/// Tombol Chat ME di header profil, dengan lencana pesan chat belum dibaca.
/// Notifikasi lain (pesanan & permintaan teman) tampil di lonceng Jelajah.
/// Tamu diarahkan ke halaman login lebih dulu.
class TombolChatHeader extends StatelessWidget {
  final Color? ikonColor;
  const TombolChatHeader({super.key, this.ikonColor});

  Future<void> _buka(BuildContext context) async {
    if (!StatePengguna.isLoggedInNotifier.value) {
      final masuk = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const HalamanLogin()),
      );
      if (masuk != true || !context.mounted) return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HalamanChat()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StateChat.belumDibacaNotifier,
      builder: (context, _) {
        final total = StateChat.belumDibacaNotifier.value;
        return TombolIkonHeader(
          ikon: Icons.chat_bubble_outline_rounded,
          tooltip: 'Chat ME',
          warnaIkon: ikonColor ?? TemaAplikasi.primary,
          onTap: () => _buka(context),
          badge: total > 0 ? LencanaHeader(jumlah: total) : null,
        );
      },
    );
  }
}

/// Tombol ikon header tanpa latar lingkaran — gaya seragam header aplikasi
/// (profil, pesanan saya, jelajah). [badge] tampil di pojok kanan atas.
class TombolIkonHeader extends StatelessWidget {
  final IconData ikon;
  final VoidCallback? onTap;
  final String tooltip;
  final double ukuranIkon;
  final Color? warnaIkon;
  final Widget? badge;

  const TombolIkonHeader({
    super.key,
    required this.ikon,
    required this.onTap,
    required this.tooltip,
    this.ukuranIkon = AppSize.headerIkon,
    this.warnaIkon,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final tombol = IconButton(
      constraints: const BoxConstraints.tightFor(
        width: AppSize.headerButton,
        height: AppSize.headerButton,
      ),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      padding: EdgeInsets.zero,
      icon: Icon(
        ikon,
        size: ukuranIkon,
        color: warnaIkon ?? AppColors.onSurface,
      ),
      tooltip: tooltip,
      onPressed: onTap,
    );

    if (badge == null) return tombol;

    return SizedBox(
      width: AppSize.headerButton,
      height: AppSize.headerButton,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          tombol,
          Positioned(
            right: LencanaHeader.jarak,
            top: LencanaHeader.jarak,
            child: IgnorePointer(child: badge!),
          ),
        ],
      ),
    );
  }
}

/// Tombol lonceng notifikasi di header — membuka Pusat Notifikasi.
/// Lencana menghitung notifikasi pesanan belum dibaca + permintaan teman.
class TombolNotifikasiHeader extends StatelessWidget {
  final double ukuranIkon;
  final Color? warnaIkon;

  const TombolNotifikasiHeader({
    super.key,
    this.ukuranIkon = AppSize.headerIkon,
    this.warnaIkon,
  });

  @override
  Widget build(BuildContext context) {
    return TombolIkonHeader(
      ikon: Icons.notifications_none_outlined,
      tooltip: 'Notifikasi',
      ukuranIkon: ukuranIkon,
      warnaIkon: warnaIkon,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const HalamanNotifikasi()),
        );
      },
      badge: ListenableBuilder(
        listenable: Listenable.merge([
          StateNotifikasi.jumlahBelumDibacaNotifier,
          StateChat.permintaanMasukNotifier,
        ]),
        builder: (context, _) {
          final jumlah =
              StateNotifikasi.jumlahBelumDibacaNotifier.value +
              StateChat.permintaanMasukNotifier.value;
          return LencanaHeader(jumlah: jumlah);
        },
      ),
    );
  }
}

class TombolTasHeader extends StatelessWidget {
  final VoidCallback? onTap;
  final Color? ikonColor;
  final bool tanpaLatarLingkaran;
  final double ukuranIkon;

  const TombolTasHeader({
    super.key,
    this.onTap,
    this.ikonColor,
    this.tanpaLatarLingkaran = false,
    this.ukuranIkon = AppSize.headerIkon,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: StatePengguna.jumlahKeranjangNotifier,
      builder: (context, totalItem, _) {
        final aksi = onTap ?? () => NavigasiUniversal.keKeranjang(context);
        final badge = totalItem > 0 ? LencanaHeader(jumlah: totalItem) : null;

        if (tanpaLatarLingkaran) {
          return TombolIkonHeader(
            ikon: Icons.shopping_bag_outlined,
            tooltip: 'Tas Belanja',
            onTap: aksi,
            ukuranIkon: ukuranIkon,
            warnaIkon: ikonColor,
            badge: badge,
          );
        }

        return CircleIconButton(
          ikon: Icons.shopping_bag_outlined,
          tooltip: 'Tas Belanja',
          onTap: aksi,
          badge: badge,
        );
      },
    );
  }
}

/// Widget Logo Brand ME Universal di Header dengan Navigasi ke Beranda
class LogoBrandHeader extends StatelessWidget {
  final VoidCallback? onTap;

  const LogoBrandHeader({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () => NavigasiUniversal.keBeranda(context),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Image.asset(
        'assets/images/logo.png',
        height: 28,
        fit: BoxFit.contain,
      ),
    );
  }
}
