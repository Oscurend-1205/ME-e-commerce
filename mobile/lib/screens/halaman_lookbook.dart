import 'package:material_ui/material_ui.dart';

import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../models/lookbook.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/foto_dummy.dart';

/// Halaman Lookbook — majalah digital. Setiap edisi (foto sampul, judul,
/// kutipan, cerita, galeri) diatur dari panel admin Filament.
///
/// Layout editorial: gambar full-bleed mepet kedua sisi layar, tipografi
/// serif besar, dan alur baca majalah (bukan kartu-kartu bertumpuk).
class HalamanLookbook extends StatefulWidget {
  const HalamanLookbook({super.key});

  @override
  State<HalamanLookbook> createState() => _HalamanLookbookState();
}

class _HalamanLookbookState extends State<HalamanLookbook> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  List<LookbookItem> _edisi = [];
  bool _memuat = true;
  String? _galat;
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _muat();
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    _tampilan.perbarui(() {
      _memuat = true;
      _galat = null;
    });
    final respon = await LayananApi.ambilLookbook();
    if (!mounted) return;
    _tampilan.perbarui(() {
      _memuat = false;
      if (respon.berhasil && respon.data is List) {
        _edisi = (respon.data as List)
            .whereType<Map>()
            .map((e) => LookbookItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
          ..sort((a, b) => a.urutan.compareTo(b.urutan));
      } else {
        _galat = respon.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Lookbook',
            onKembali: () => Navigator.pop(context),
          ),
          bodyPadding: EdgeInsets.zero,
          body: _memuat
              ? _skeleton()
              : _galat != null && _edisi.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.layar,
                      ),
                      child: AppErrorState(pesan: _galat!, onCobaLagi: _muat),
                    )
                  : _edisi.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.layar,
                          ),
                          child: AppEmptyState(
                            ikon: Icons.menu_book_outlined,
                            judul: 'Lookbook segera hadir',
                            pesan:
                                'Edisi majalah ME akan tampil di sini setelah dirilis.',
                            onAksi: _muat,
                            labelAksi: 'Muat ulang',
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _muat,
                          color: AppColors.onSurface,
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: _edisi.length,
                            itemBuilder: (context, i) => FadeSlideIn(
                              aktif: _animasiMasuk,
                              delay: MotionDur.staggerKartu * (i % 6),
                              dari: const Offset(0, 24),
                              child: _EdisiLookbook(
                                edisi: _edisi[i],
                                nomor: i + 1,
                                total: _edisi.length,
                              ),
                            ),
                          ),
                        ),
        );
      },
    );
  }

  Widget _skeleton() {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        AppSkeleton.kotak(
          height: MediaQuery.of(context).size.height * 0.62,
        ),
        const SizedBox(height: AppSpace.s20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSkeleton.kotak(
                height: 30,
                width: 230,
                radius: AppRadius.pillAll,
              ),
              const SizedBox(height: AppSpace.s10),
              AppSkeleton.kotak(
                height: 14,
                width: 170,
                radius: AppRadius.pillAll,
              ),
              const SizedBox(height: AppSpace.s20),
              AppSkeleton.kotak(height: 15, radius: AppRadius.pillAll),
              const SizedBox(height: AppSpace.s8),
              AppSkeleton.kotak(height: 15, radius: AppRadius.pillAll),
              const SizedBox(height: AppSpace.s8),
              AppSkeleton.kotak(
                height: 15,
                width: 220,
                radius: AppRadius.pillAll,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s24),
        AppSkeleton.kotak(
          height: MediaQuery.of(context).size.width * 1.2,
        ),
      ],
    );
  }
}

/// Satu edisi lookbook bergaya sebaran majalah: foto full-bleed mepet
/// tepi layar, judul serif besar, kutipan, cerita, dan galeri asimetris.
class _EdisiLookbook extends StatelessWidget {
  final LookbookItem edisi;
  final int nomor;
  final int total;

  const _EdisiLookbook({
    required this.edisi,
    required this.nomor,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final paragraf = edisi.cerita
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final lebar = MediaQuery.of(context).size.width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Sampul full-bleed ──────────────────────────────────────────
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: AppColors.surfaceMuted,
                child: FotoDummy.bangunGambar(
                  url: edisi.gambarUtamaUrl,
                  fit: BoxFit.cover,
                  cacheWidth: 1080,
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x73000000),
                      Colors.transparent,
                      Color(0xCC000000),
                    ],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
              // Kop edisi di tepi atas
              Positioned(
                left: AppSpace.layar,
                right: AppSpace.layar,
                top: AppSpace.s24,
                child: Row(
                  children: [
                    Text(
                      edisi.edisi.toUpperCase(),
                      style: AppText.label.copyWith(
                        color: AppColors.onPhoto,
                        letterSpacing: 2.5,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'ME LOOKBOOK — ${nomor.toString().padLeft(2, '0')}/${total.toString().padLeft(2, '0')}',
                      style: AppText.label.copyWith(
                        color: AppColors.onPhotoMuted,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              // Judul besar di dasar foto
              Positioned(
                left: AppSpace.layar,
                right: AppSpace.layar,
                bottom: AppSpace.s24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (edisi.subjudul.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s8),
                        child: Text(
                          edisi.subjudul.toUpperCase(),
                          style: AppText.label.copyWith(
                            color: AppColors.onPhotoMuted,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    Text(
                      edisi.judul,
                      style: AppText.display.copyWith(
                        color: AppColors.onPhoto,
                        fontSize: 34,
                        height: 1.12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Pembuka edisi: kutipan + cerita ────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.layar,
            AppSpace.s24,
            AppSpace.layar,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (edisi.kutipan.isNotEmpty) ...[
                Text(
                  edisi.kutipan,
                  style: AppText.display.copyWith(
                    fontSize: 22,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpace.s24),
                const Divider(color: AppColors.divider, height: 1),
                const SizedBox(height: AppSpace.s24),
              ],
              if (paragraf.isNotEmpty)
                ...paragraf.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s16),
                        child: Text(
                          entry.value,
                          style: AppText.body.copyWith(
                            fontSize: 14.5,
                            height: 1.8,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        ),

        // ── Galeri: foto pertama full-bleed, sisanya grid 2 kolom ──────
        if (edisi.galeriUrls.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s24),
          AspectRatio(
            aspectRatio: lebar / (lebar * 1.1),
            child: FotoDummy.bangunGambar(
              url: edisi.galeriUrls.first,
              fit: BoxFit.cover,
              cacheWidth: 1200,
            ),
          ),
          if (edisi.galeriUrls.length > 1) ...[
            const SizedBox(height: AppSpace.s12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpace.s12,
                crossAxisSpacing: AppSpace.s12,
                childAspectRatio: 3 / 4,
                children: edisi.galeriUrls
                    .skip(1)
                    .map(
                      (url) => ClipRRect(
                        borderRadius: AppRadius.thumbAll,
                        child: FotoDummy.bangunGambar(
                          url: url,
                          fit: BoxFit.cover,
                          cacheWidth: 640,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.s40),
        ],
      ],
    );
  }
}
