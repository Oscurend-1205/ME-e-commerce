import 'package:material_ui/material_ui.dart';

import '../../../models/chat.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../services/state_chat.dart';
import '../../../services/state_notifikasi.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/avatar_chat.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../riwayat_pesanan/presentation/halaman_riwayat_pesanan.dart';
import '../data/notifikasi_repository_impl.dart';
import '../domain/aturan_notifikasi.dart';
import '../domain/notifikasi_repository.dart';
import '../domain/usecases/muat_permintaan_teman.dart';
import '../domain/usecases/terima_permintaan_teman.dart';
import '../domain/usecases/tolak_permintaan_teman.dart';
import 'notifikasi_controller.dart';

/// Pusat notifikasi non-chat: permintaan pertemanan dan riwayat notifikasi
/// pesanan. Dibelanjai dari lonceng di header Jelajah.
class HalamanNotifikasi extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final NotifikasiRepository repositori;

  const HalamanNotifikasi({
    super.key,
    this.repositori = const NotifikasiRepositoryImpl(),
  });

  @override
  State<HalamanNotifikasi> createState() => _HalamanNotifikasiState();
}

class _HalamanNotifikasiState extends State<HalamanNotifikasi> {
  late final NotifikasiController _c = NotifikasiController(
    muatPermintaan: MuatPermintaanTeman(widget.repositori),
    terima: TerimaPermintaanTeman(widget.repositori),
    tolak: TolakPermintaanTeman(widget.repositori),
    daftarNotifikasi: StateNotifikasi.daftarNotifier,
    jumlahBelumDibaca: StateNotifikasi.jumlahBelumDibacaNotifier,
    permintaanMasukBerubah: StateChat.permintaanMasukNotifier,
    periksaChat: () => StateChat.periksa(tampilkanNotifikasi: false),
    tandaiDibaca: StateNotifikasi.tandaiDibaca,
    tandaiSemuaDibaca: StateNotifikasi.tandaiSemuaDibaca,
  );
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _c.mulai();
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _prosesPermintaan(PermintaanTeman p, {required bool terima}) {
    _c.prosesPermintaan(
      p,
      terima: terima,
      saatPesan: (pesan) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesan),
            duration: const Duration(milliseconds: 1500),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _c,
    builder: (context, _) => _bangun(context),
  );

  Widget _bangun(BuildContext context) {
    return AppScaffold(
      header: HeaderNavigasi(
        judul: 'Notifikasi',
        onKembali: () => Navigator.maybePop(context),
        aksiKanan: ListenableBuilder(
          listenable: _c.jumlahBelumDibaca,
          builder: (context, _) {
            if (_c.jumlahBelumDibaca.value <= 0) {
              return const SizedBox.shrink();
            }
            return TextButton(
              onPressed: _c.tandaiSemuaDibaca,
              child: Text(
                'Tandai dibaca',
                style: AppText.caption.copyWith(
                  color: AppColors.onSurfaceMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          },
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          _c.daftarNotifikasi,
          _c.permintaanMasukBerubah,
        ]),
        builder: (context, _) {
          final notif = _c.daftarNotifikasi.value;
          final masuk = _c.masuk;
          final adaPermintaan = masuk.isNotEmpty;
          final adaNotif = notif.isNotEmpty;

          if (_c.memuat) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!adaPermintaan && !adaNotif) {
            return AppEmptyState(
              ikon: Icons.notifications_none_rounded,
              judul: 'Tidak ada notifikasi',
              pesan:
                  'Notifikasi pesanan dan permintaan pertemanan akan muncul di sini.',
            );
          }

          return RefreshIndicator(
            onRefresh: _c.segarkan,
            color: AppColors.onSurface,
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpace.bawah),
              children: [
                if (adaPermintaan) ...[
                  const SizedBox(height: AppSpace.s8),
                  _bagianJudul('Permintaan pertemanan (${masuk.length})'),
                  ...masuk.asMap().entries.map((entry) {
                    final i = entry.key;
                    final p = entry.value;
                    return FadeSlideIn(
                      aktif: _animasiMasuk,
                      delay: MotionDur.staggerKartu * (i % 8),
                      dari: const Offset(0, 14),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpace.s10,
                          left: AppSpace.layar,
                          right: AppSpace.layar,
                        ),
                        child: _KartuPermintaanTeman(
                          permintaan: p,
                          onTerima: () => _prosesPermintaan(p, terima: true),
                          onTolak: () => _prosesPermintaan(p, terima: false),
                        ),
                      ),
                    );
                  }),
                ],
                if (adaNotif) ...[
                  const SizedBox(height: AppSpace.s8),
                  _bagianJudul('Riwayat pesanan'),
                  ...notif.asMap().entries.map((entry) {
                    final i = entry.key;
                    final n = entry.value;
                    return FadeSlideIn(
                      aktif: _animasiMasuk,
                      delay: MotionDur.staggerKartu * ((i + masuk.length) % 8),
                      dari: const Offset(0, 14),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpace.s10,
                          left: AppSpace.layar,
                          right: AppSpace.layar,
                        ),
                        child: _KartuNotifikasiPesanan(
                          item: n,
                          onTap: () {
                            if (!n.sudahDibaca) {
                              _c.tandaiDibaca(n.id);
                            }
                            if (AturanNotifikasi.bisaDibuka(n.nomorPesanan)) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const HalamanRiwayatPesanan(),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: AppSpace.s24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _bagianJudul(String teks) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.layar,
      AppSpace.s8,
      AppSpace.layar,
      AppSpace.s12,
    ),
    child: Text(
      teks,
      style: AppText.label.copyWith(
        color: AppColors.onSurfaceMuted,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Kartu permintaan pertemanan dengan tombol Terima/Tolak.
class _KartuPermintaanTeman extends StatelessWidget {
  final PermintaanTeman permintaan;
  final VoidCallback onTerima;
  final VoidCallback onTolak;

  const _KartuPermintaanTeman({
    required this.permintaan,
    required this.onTerima,
    required this.onTolak,
  });

  @override
  Widget build(BuildContext context) {
    final p = permintaan;
    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Column(
        children: [
          Row(
            children: [
              AvatarChat(
                nama: p.pelanggan.nama,
                foto: p.pelanggan.foto,
                ukuran: 44,
              ),
              const SizedBox(width: AppSpace.s14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.pelanggan.nama,
                      style: AppText.title.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${p.pelanggan.kodeProfil} · ingin berteman',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s14),
          Row(
            children: [
              Expanded(
                child: SecondaryPillButton(label: 'Tolak', onPressed: onTolak),
              ),
              const SizedBox(width: AppSpace.s10),
              Expanded(
                child: PrimaryPillButton(label: 'Terima', onPressed: onTerima),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu satu notifikasi pesanan.
class _KartuNotifikasiPesanan extends StatelessWidget {
  final ItemNotifikasi item;
  final VoidCallback onTap;

  const _KartuNotifikasiPesanan({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final n = item;
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 20,
              color: AppColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        n.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title.copyWith(
                          fontSize: 14,
                          fontWeight: n.sudahDibaca
                              ? FontWeight.w500
                              : FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      AturanNotifikasi.formatWaktu(n.waktu, DateTime.now()),
                      style: AppText.caption,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  n.pesan,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    fontSize: 13,
                    color: n.sudahDibaca
                        ? AppColors.onSurfaceMuted
                        : AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (!n.sudahDibaca) ...[
            const SizedBox(width: AppSpace.s8),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.info,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
