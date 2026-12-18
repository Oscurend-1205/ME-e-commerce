import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/avatar_chat.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../data/chat_repository_impl.dart';
import '../domain/chat_repository.dart';
import 'tambah_teman_controller.dart';

/// Tambah teman dengan memasukkan ID profil (mis. ME7K2Q9X).
class HalamanTambahTeman extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final ChatRepository repositori;

  const HalamanTambahTeman({
    super.key,
    this.repositori = const ChatRepositoryImpl(),
  });

  @override
  State<HalamanTambahTeman> createState() => _HalamanTambahTemanState();
}

class _HalamanTambahTemanState extends State<HalamanTambahTeman> {
  late final TambahTemanController _c = TambahTemanController(
    repo: widget.repositori,
  );
  final TextEditingController _kode = TextEditingController();

  @override
  void initState() {
    super.initState();
    _c.mulai();
  }

  @override
  void dispose() {
    _kode.dispose();
    _c.dispose();
    super.dispose();
  }

  Future<void> _cari() async {
    final kode = _kode.text.trim();
    if (kode.isEmpty) return;
    FocusScope.of(context).unfocus();
    await _c.cari(kode);
  }

  Future<void> _aksi() async {
    final respon = await _c.aksi();
    if (respon == null || !mounted) return;

    final berhasil = respon is Sukses<String>;
    AppToast.tampilkan(
      context,
      pesan: switch (respon) {
        Sukses(:final data) => data,
        Gagal(:final pesan) => pesan,
      },
      ikon: berhasil ? Icons.check_circle_rounded : Icons.error_outline_rounded,
      warnaIkon: berhasil ? AppColors.onSurface : AppColors.danger,
    );
    if (berhasil) {
      _c.periksaRingkasan();
      await _cari();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => AppScaffold(
        header: HeaderNavigasi(
          judul: 'Tambah teman',
          onKembali: () => Navigator.pop(context),
        ),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: AppSpace.s8),
            FadeSlideIn(
              dari: const Offset(0, 14),
              child: ValueListenableBuilder<ProfilChat?>(
                valueListenable: widget.repositori.profilSaya,
                builder: (context, profil, _) => SoftCard(
                  padding: const EdgeInsets.all(AppSpace.s16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ID profil Anda',
                              style: AppText.label.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpace.s4),
                            Text(
                              profil?.kodeProfil ?? '...',
                              style: AppText.h1.copyWith(
                                fontSize: 22,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Tombol pil melebar penuh; di dalam Row perlu lebar tetap.
                      SizedBox(
                        width: 112,
                        child: SecondaryPillButton(
                          label: 'Salin',
                          ikon: Icons.copy_rounded,
                          onPressed: profil == null
                              ? null
                              : () {
                                  Clipboard.setData(
                                    ClipboardData(text: profil.kodeProfil),
                                  );
                                  AppToast.tampilkan(
                                    context,
                                    pesan:
                                        'ID profil disalin: ${profil.kodeProfil}',
                                    ikon: Icons.copy_rounded,
                                  );
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s24),
            FadeSlideIn(
              delay: MotionDur.staggerJudul,
              dari: const Offset(0, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cari lewat ID profil',
                    style: AppText.label.copyWith(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: AppSpace.s8),
                  TextField(
                    controller: _kode,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _cari(),
                    style: AppText.body.copyWith(color: AppColors.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Contoh: ME7K2Q9X',
                      hintStyle: AppText.caption,
                      filled: true,
                      fillColor: AppColors.surfaceMuted,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s16,
                        vertical: AppSpace.s14,
                      ),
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
                      suffixIcon: IconButton(
                        icon: _c.mencari
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onSurface,
                                ),
                              )
                            : const Icon(
                                Icons.search_rounded,
                                color: AppColors.onSurfaceMuted,
                              ),
                        onPressed: _c.mencari ? null : _cari,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            if (_c.galat != null)
              FadeSlideIn(
                dari: const Offset(0, 10),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s8),
                  child: Text(
                    _c.galat!,
                    style: AppText.caption.copyWith(color: AppColors.danger),
                  ),
                ),
              ),
            if (_c.hasil != null)
              FadeSlideIn(
                dari: const Offset(0, 14),
                child: SoftCard(
                  padding: const EdgeInsets.all(AppSpace.s16),
                  child: Row(
                    children: [
                      AvatarChat(
                        nama: _c.hasil!.nama,
                        foto: _c.hasil!.foto,
                        ukuran: 52,
                      ),
                      const SizedBox(width: AppSpace.s14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_c.hasil!.nama, style: AppText.title),
                            const SizedBox(height: AppSpace.s4),
                            Text(_c.hasil!.kodeProfil, style: AppText.caption),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpace.s8),
                      _c.tombol.aktif
                          ? Flexible(
                              child: PrimaryPillButton(
                                label: _c.mengirim ? '…' : _c.tombol.label,
                                loading: _c.mengirim,
                                onPressed: _aksi,
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.s14,
                                vertical: AppSpace.s8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: AppRadius.pillAll,
                              ),
                              child: Text(
                                _c.tombol.label,
                                style: AppText.caption.copyWith(
                                  color: AppColors.onSurfaceMuted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpace.s24),
          ],
        ),
      ),
    );
  }
}
