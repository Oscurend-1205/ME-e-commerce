import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import '../../../widgets/foto_dummy.dart';
import '../domain/penyedia_foto.dart';

/// Pratinjau foto profil layar penuh (zoom/geser).
void tampilkanPreviewFoto(BuildContext context, String urlFoto) {
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: AspectRatio(
              aspectRatio: 1,
              child: FotoDummy.bangunGambar(
                url: urlFoto,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              onPressed: () => Navigator.pop(ctx),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.6),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Lembar pilihan foto profil: lihat, kamera, galeri.
void tampilkanPemilihAvatar(
  BuildContext context, {
  required VoidCallback onLihat,
  required void Function(SumberFoto sumber) onPilihSumber,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: TemaAplikasi.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: TemaAplikasi.borderGray,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'FOTO PROFIL',
                  style: TextStyle(
                    fontSize: 13,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                    color: TemaAplikasi.primary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(height: 8, color: TemaAplikasi.borderGray),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.visibility_outlined,
                color: TemaAplikasi.primary,
              ),
              title: const Text(
                'Lihat Foto Terpasang',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(ctx);
                onLihat();
              },
            ),
            ItemSumberFoto.kamera(
              onTap: () {
                Navigator.pop(ctx);
                onPilihSumber(SumberFoto.kamera);
              },
            ),
            ItemSumberFoto.galeri(
              onTap: () {
                Navigator.pop(ctx);
                onPilihSumber(SumberFoto.galeri);
              },
            ),
          ],
        ),
      );
    },
  );
}

/// Baris pilihan sumber foto (kamera / galeri).
class ItemSumberFoto extends StatelessWidget {
  final IconData ikon;
  final String label;
  final VoidCallback onTap;

  const ItemSumberFoto._({
    required this.ikon,
    required this.label,
    required this.onTap,
  });

  const ItemSumberFoto.kamera({required VoidCallback onTap})
    : this._(
        ikon: Icons.photo_camera_outlined,
        label: 'Ambil Foto Langsung (Kamera)',
        onTap: onTap,
      );

  const ItemSumberFoto.galeri({required VoidCallback onTap})
    : this._(
        ikon: Icons.photo_library_outlined,
        label: 'Pilih dari Galeri',
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(ikon, color: TemaAplikasi.primary),
      title: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      onTap: onTap,
    );
  }
}
