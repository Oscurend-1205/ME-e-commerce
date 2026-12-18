import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../theme.dart';
import '../../../widgets/foto_dummy.dart';
import 'katalog_controller.dart';

/// Foto lingkaran story berdasarkan urutannya.
String fotoStory(int indeks, {required bool modeJelajah}) => modeJelajah
    ? '${Konstan.storageUrl}/story-${indeks + 1}.jpg'
    : FotoDummy.stories[indeks];

/// Story / Category Highlight (lingkaran horizontal) di tab Jelajah.
class StoryHighlights extends StatelessWidget {
  final KatalogController c;
  const StoryHighlights({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: TemaAplikasi.surfaceWhite,
      padding: const EdgeInsets.symmetric(vertical: 14),
      // Item dibagi rata selebar layar: lingkaran paling kiri & kanan pas
      // dengan tepi kiri-kanan perangkat, jarak antar lingkaran seragam.
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: c.stories.asMap().entries.map((e) {
            final story = e.value;
            final isSelected = c.storyTerpilih == story.label;

            return Expanded(
              child: InkWell(
                onTap: () => c.pilihStory(story),
                borderRadius: BorderRadius.circular(36),
                child: Column(
                  children: [
                    // Lingkaran Foto dengan Indikator Aktif Bergradasi Sesuai cek-beranda.html
                    Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: isSelected
                            ? const LinearGradient(
                                begin: Alignment.bottomLeft,
                                end: Alignment.topRight,
                                colors: [
                                  TemaAplikasi.primary,
                                  TemaAplikasi.secondary,
                                  Color(0xFFE5E2E1),
                                ],
                              )
                            : null,
                        border: isSelected
                            ? null
                            : Border.all(
                                color: const Color(0xFFE2E2E2),
                                width: 1.5,
                              ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: TemaAplikasi.surfaceWhite,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: FotoDummy.bangunGambar(
                            url: fotoStory(e.key, modeJelajah: c.modeJelajah),
                            fit: BoxFit.cover,
                            cacheWidth: 256,
                            fallbackWidget: Container(
                              color: isSelected
                                  ? TemaAplikasi.primary
                                  : TemaAplikasi.surfaceContainer,
                              child: Icon(
                                Icons.checkroom_outlined,
                                size: 24,
                                color: isSelected
                                    ? TemaAplikasi.onPrimary
                                    : TemaAplikasi.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      story.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        letterSpacing: 0.3,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? TemaAplikasi.primary
                            : TemaAplikasi.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
