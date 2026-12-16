import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_chat.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/avatar_chat.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';

/// Tambah teman dengan memasukkan ID profil (mis. ME7K2Q9X).
class HalamanTambahTeman extends StatefulWidget {
  const HalamanTambahTeman({super.key});

  @override
  State<HalamanTambahTeman> createState() => _HalamanTambahTemanState();
}

class _HalamanTambahTemanState extends State<HalamanTambahTeman> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final TextEditingController _kode = TextEditingController();
  ProfilChat? _hasil;
  String? _galat;
  bool _mencari = false;
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    StateChat.muatProfilSaya();
  }

  @override
  void dispose() {
    _kode.dispose();
    _tampilan.dispose();
    super.dispose();
  }

  Future<void> _cari() async {
    final kode = _kode.text.trim();
    if (kode.isEmpty) return;
    FocusScope.of(context).unfocus();
    _tampilan.perbarui(() {
      _mencari = true;
      _galat = null;
      _hasil = null;
    });
    final respon = await LayananApi.cariProfilChat(kode);
    if (!mounted) return;
    _tampilan.perbarui(() {
      _mencari = false;
      if (respon.berhasil && respon.data is Map) {
        _hasil = ProfilChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
      } else {
        _galat = respon.message;
      }
    });
  }

  Future<void> _aksi() async {
    final hasil = _hasil;
    if (hasil == null) return;
    _tampilan.perbarui(() => _mengirim = true);

    final respon = hasil.status == 'meminta_pertemanan' && hasil.permintaanId != null
        ? await LayananApi.terimaPermintaanTeman(hasil.permintaanId!)
        : await LayananApi.kirimPermintaanTeman(hasil.kodeProfil);
    if (!mounted) return;

    _tampilan.perbarui(() => _mengirim = false);
    AppToast.tampilkan(
      context,
      pesan: respon.message,
      ikon: respon.berhasil
          ? Icons.check_circle_rounded
          : Icons.error_outline_rounded,
      warnaIkon: respon.berhasil ? AppColors.onSurface : AppColors.danger,
    );
    if (respon.berhasil) {
      StateChat.periksa(tampilkanNotifikasi: false);
      await _cari();
    }
  }

  ({String label, bool aktif}) get _tombol {
    switch (_hasil?.status) {
      case 'diri_sendiri':
        return (label: 'INI ID ANDA', aktif: false);
      case 'teman':
        return (label: 'SUDAH BERTEMAN', aktif: false);
      case 'menunggu_konfirmasi':
        return (label: 'MENUNGGU KONFIRMASI', aktif: false);
      case 'meminta_pertemanan':
        return (label: 'TERIMA PERMINTAAN', aktif: true);
      default:
        return (label: 'TAMBAH TEMAN', aktif: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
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
                valueListenable: StateChat.profilSayaNotifier,
                builder: (context, profil, _) => SoftCard(
                  padding: const EdgeInsets.all(AppSpace.s16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ID profil Anda', style: AppText.label.copyWith(
                              color: AppColors.onSurface,
                            )),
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
                      SecondaryPillButton(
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
                                  pesan: 'ID profil disalin: ${profil.kodeProfil}',
                                  ikon: Icons.copy_rounded,
                                );
                              },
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
                  Text('Cari lewat ID profil', style: AppText.label.copyWith(
                    color: AppColors.onSurface,
                  )),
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
                        icon: _mencari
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
                        onPressed: _mencari ? null : _cari,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            if (_galat != null)
              FadeSlideIn(
                dari: const Offset(0, 10),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s8),
                  child: Text(
                    _galat!,
                    style: AppText.caption.copyWith(color: AppColors.danger),
                  ),
                ),
              ),
            if (_hasil != null)
              FadeSlideIn(
                dari: const Offset(0, 14),
                child: SoftCard(
                  padding: const EdgeInsets.all(AppSpace.s16),
                  child: Row(
                    children: [
                      AvatarChat(
                        nama: _hasil!.nama,
                        foto: _hasil!.foto,
                        ukuran: 52,
                      ),
                      const SizedBox(width: AppSpace.s14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_hasil!.nama, style: AppText.title),
                            const SizedBox(height: AppSpace.s4),
                            Text(_hasil!.kodeProfil, style: AppText.caption),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpace.s8),
                      _tombol.aktif
                          ? Flexible(
                              child: PrimaryPillButton(
                                label: _mengirim ? '…' : _tombol.label,
                                loading: _mengirim,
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
                                _tombol.label,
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
