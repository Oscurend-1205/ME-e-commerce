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
import 'pilih_teman_controller.dart';

/// Pilih teman dari kontak untuk membuat grup baru, atau menambah anggota
/// ke grup yang sudah ada ([grupId] diisi). Mengembalikan [PercakapanChat].
class HalamanPilihTeman extends StatefulWidget {
  final List<ProfilChat> teman;
  final int? grupId;
  final Set<int> sudahAnggota;

  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final ChatRepository repositori;

  const HalamanPilihTeman({
    super.key,
    required this.teman,
    this.grupId,
    this.sudahAnggota = const {},
    this.repositori = const ChatRepositoryImpl(),
  });

  @override
  State<HalamanPilihTeman> createState() => _HalamanPilihTemanState();
}

class _HalamanPilihTemanState extends State<HalamanPilihTeman> {
  late final PilihTemanController _c = PilihTemanController(
    repo: widget.repositori,
    teman: widget.teman,
    grupId: widget.grupId,
    sudahAnggota: widget.sudahAnggota,
  );
  final TextEditingController _nama = TextEditingController();

  @override
  void dispose() {
    _nama.dispose();
    _c.dispose();
    super.dispose();
  }

  void _toast(String pesan) => AppToast.tampilkan(
    context,
    pesan: pesan,
    ikon: Icons.error_outline_rounded,
    warnaIkon: AppColors.danger,
  );

  Future<void> _simpan() async {
    final nama = _nama.text.trim();
    final galat = _c.validasi(nama);
    if (galat != null) {
      _toast(galat);
      return;
    }

    final respon = await _c.simpan(nama);
    if (!mounted) return;

    switch (respon) {
      case Sukses(:final data):
        Navigator.pop(context, data);
      case Gagal(:final pesan):
        _toast(pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => AppScaffold(
        header: HeaderNavigasi(
          judul: _c.modeTambah ? 'Tambah anggota' : 'Grup baru',
          onKembali: () => Navigator.pop(context),
        ),
        body: Column(
          children: [
            if (!_c.modeTambah)
              FadeSlideIn(
                dari: const Offset(0, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nama grup',
                      style: AppText.label.copyWith(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: AppSpace.s8),
                    TextField(
                      controller: _nama,
                      maxLength: 100,
                      style: AppText.body.copyWith(color: AppColors.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Contoh: Komunitas ME',
                        hintStyle: AppText.caption,
                        counterText: '',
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
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpace.s20),
            FadeSlideIn(
              dari: const Offset(0, 14),
              child: Text(
                'Pilih dari kontak (${_c.dipilih.length} dipilih)',
                style: AppText.title.copyWith(fontSize: 13),
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            Expanded(
              child: _c.pilihan.isEmpty
                  ? Center(
                      child: Text(
                        'Semua teman Anda sudah menjadi anggota grup ini.',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(height: 1.5),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _c.pilihan.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpace.s8),
                      itemBuilder: (context, i) {
                        final t = _c.pilihan[i];
                        final aktif = _c.dipilih.contains(t.id);
                        return FadeSlideIn(
                          aktif: true,
                          delay: MotionDur.staggerKartu * (i % 8),
                          dari: const Offset(0, 12),
                          child: SoftCard(
                            padding: EdgeInsets.zero,
                            onTap: () => _c.ganti(t.id),
                            semanticLabel: t.nama,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.s16,
                                vertical: AppSpace.s10,
                              ),
                              child: Row(
                                children: [
                                  AvatarChat(
                                    nama: t.nama,
                                    foto: t.foto,
                                    ukuran: 44,
                                  ),
                                  const SizedBox(width: AppSpace.s14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.nama,
                                          style: AppText.title.copyWith(
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          t.kodeProfil,
                                          style: AppText.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    aktif
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_off_rounded,
                                    size: 22,
                                    color: aktif
                                        ? AppColors.primary
                                        : AppColors.onSurfaceMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        bottomPanel: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryPillButton(
              label: _c.menyimpan
                  ? 'Menyimpan…'
                  : _c.modeTambah
                  ? 'Tambahkan ke grup'
                  : 'Buat grup',
              loading: _c.menyimpan,
              onPressed: _simpan,
            ),
          ],
        ),
      ),
    );
  }
}
