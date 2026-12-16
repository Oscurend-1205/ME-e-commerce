import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import 'foto_dummy.dart';

/// Avatar bulat untuk teman / percakapan; fallback ke inisial atau ikon grup.
class AvatarChat extends StatelessWidget {
  final String nama;
  final String? foto;
  final double ukuran;
  final bool grup;

  const AvatarChat({
    super.key,
    required this.nama,
    this.foto,
    this.ukuran = 44,
    this.grup = false,
  });

  @override
  Widget build(BuildContext context) {
    final inisial = nama.trim().isEmpty ? '?' : nama.trim()[0].toUpperCase();
    final fallback = Container(
      color: grup ? AppColors.onSurfaceMuted : AppColors.primary,
      alignment: Alignment.center,
      child: grup
          ? Icon(Icons.groups_rounded, color: Colors.white, size: ukuran * 0.5)
          : Text(
              inisial,
              style: TextStyle(
                color: Colors.white,
                fontSize: ukuran * 0.4,
                fontWeight: FontWeight.w700,
              ),
            ),
    );

    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: ClipOval(
        child: (foto == null || foto!.isEmpty)
            ? fallback
            : FotoDummy.bangunGambar(
                url: foto!,
                width: ukuran,
                height: ukuran,
                fallbackWidget: fallback,
              ),
      ),
    );
  }
}

/// Lencana angka kecil (mis. jumlah belum dibaca).
class LencanaAngka extends StatelessWidget {
  final int jumlah;
  const LencanaAngka({super.key, required this.jumlah});

  @override
  Widget build(BuildContext context) {
    if (jumlah <= 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        jumlah > 99 ? '99+' : '$jumlah',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }
}
