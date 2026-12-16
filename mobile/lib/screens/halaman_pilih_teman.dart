import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/avatar_chat.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';

/// Pilih teman dari kontak untuk membuat grup baru, atau menambah anggota
/// ke grup yang sudah ada ([grupId] diisi). Mengembalikan [PercakapanChat].
class HalamanPilihTeman extends StatefulWidget {
  final List<ProfilChat> teman;
  final int? grupId;
  final Set<int> sudahAnggota;

  const HalamanPilihTeman({
    super.key,
    required this.teman,
    this.grupId,
    this.sudahAnggota = const {},
  });

  @override
  State<HalamanPilihTeman> createState() => _HalamanPilihTemanState();
}

class _HalamanPilihTemanState extends State<HalamanPilihTeman> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final TextEditingController _nama = TextEditingController();
  final Set<int> _dipilih = {};
  bool _menyimpan = false;

  bool get _modeTambah => widget.grupId != null;

  List<ProfilChat> get _pilihan =>
      widget.teman.where((t) => !widget.sudahAnggota.contains(t.id)).toList();

  @override
  void dispose() {
    _nama.dispose();
    _tampilan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final nama = _nama.text.trim();
    String? galat;
    if (!_modeTambah && nama.isEmpty) galat = 'Isi nama grup terlebih dahulu.';
    if (_dipilih.isEmpty) galat = 'Pilih minimal satu teman.';
    if (galat != null) {
      AppToast.tampilkan(
        context,
        pesan: galat,
        ikon: Icons.error_outline_rounded,
        warnaIkon: AppColors.danger,
      );
      return;
    }

    _tampilan.perbarui(() => _menyimpan = true);
    final respon = _modeTambah
        ? await LayananApi.tambahAnggotaGrup(widget.grupId!, _dipilih.toList())
        : await LayananApi.buatGrupChat(nama, _dipilih.toList());
    if (!mounted) return;
    _tampilan.perbarui(() => _menyimpan = false);

    if (respon.berhasil && respon.data is Map) {
      Navigator.pop(context, PercakapanChat.fromJson(Map<String, dynamic>.from(respon.data as Map)));
    } else {
      AppToast.tampilkan(
        context,
        pesan: respon.message,
        ikon: Icons.error_outline_rounded,
        warnaIkon: AppColors.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) => AppScaffold(
        header: HeaderNavigasi(
          judul: _modeTambah ? 'Tambah anggota' : 'Grup baru',
          onKembali: () => Navigator.pop(context),
        ),
        body: Column(
          children: [
            if (!_modeTambah)
              FadeSlideIn(
                dari: const Offset(0, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nama grup', style: AppText.label.copyWith(color: AppColors.onSurface)),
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
                          borderSide: const BorderSide(color: AppColors.primary),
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
                'Pilih dari kontak (${_dipilih.length} dipilih)',
                style: AppText.title.copyWith(fontSize: 13),
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            Expanded(
              child: _pilihan.isEmpty
                  ? Center(
                      child: Text(
                        'Semua teman Anda sudah menjadi anggota grup ini.',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(height: 1.5),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _pilihan.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s8),
                      itemBuilder: (context, i) {
                        final t = _pilihan[i];
                        final aktif = _dipilih.contains(t.id);
                        return FadeSlideIn(
                          aktif: true,
                          delay: MotionDur.staggerKartu * (i % 8),
                          dari: const Offset(0, 12),
                          child: SoftCard(
                            padding: EdgeInsets.zero,
                            onTap: () => _tampilan.perbarui(() {
                              aktif ? _dipilih.remove(t.id) : _dipilih.add(t.id);
                            }),
                            semanticLabel: t.nama,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.s16,
                                vertical: AppSpace.s10,
                              ),
                              child: Row(
                                children: [
                                  AvatarChat(nama: t.nama, foto: t.foto, ukuran: 44),
                                  const SizedBox(width: AppSpace.s14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(t.nama, style: AppText.title.copyWith(fontSize: 14)),
                                        Text(t.kodeProfil, style: AppText.caption),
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
              label: _menyimpan
                  ? 'Menyimpan…'
                  : _modeTambah
                      ? 'Tambahkan ke grup'
                      : 'Buat grup',
              loading: _menyimpan,
              onPressed: _simpan,
            ),
          ],
        ),
      ),
    );
  }
}
