import 'package:material_ui/material_ui.dart';

import '../models/alamat.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_alamat.dart';
import '../services/state_pengguna.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/app_toast.dart';
import '../widgets/dialog_konfirmasi.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import 'halaman_login.dart';
import 'halaman_tambah_alamat.dart';

/// Buku alamat akun. Data berasal dari [StateAlamat] (server) sehingga
/// alamat yang sama langsung tersedia di Checkout.
class HalamanBukuAlamat extends StatefulWidget {
  const HalamanBukuAlamat({super.key});

  @override
  State<HalamanBukuAlamat> createState() => _HalamanBukuAlamatState();
}

class _HalamanBukuAlamatState extends State<HalamanBukuAlamat> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  String _filter = 'Semua';
  bool _animasiMasuk = true;

  List<Alamat> get _daftarAlamat => StateAlamat.daftar;

  @override
  void initState() {
    super.initState();
    StateAlamat.muat();
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  void _tampilkanPesan(String pesan, {bool galat = false}) {
    if (!mounted) return;
    AppToast.tampilkan(
      context,
      pesan: pesan,
      ikon: galat ? Icons.error_outline_rounded : Icons.check_circle_rounded,
      warnaIkon: galat ? AppColors.danger : AppColors.onSurface,
    );
  }

  Future<void> _bukaTambahAlamat() async {
    if (!StatePengguna.isLoggedInNotifier.value) {
      final hasil = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const HalamanLogin()),
      );
      if (hasil == true && mounted) {
        await StateAlamat.muat();
      }
      return;
    }

    // Form menyimpan langsung ke server lalu memperbarui StateAlamat.
    final alamatBaru = await Navigator.push<Alamat>(
      context,
      MaterialPageRoute(builder: (_) => const HalamanTambahAlamat()),
    );
    if (alamatBaru != null) _tampilkanPesan('Alamat berhasil disimpan.');
  }

  Future<void> _ubahAlamat(Alamat alamat) async {
    final hasil = await Navigator.push<Alamat>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanTambahAlamat(alamatAwal: alamat),
      ),
    );
    if (hasil != null) _tampilkanPesan('Alamat berhasil diperbarui.');
  }

  Future<void> _jadikanUtama(Alamat alamat) async {
    final galat = await StateAlamat.jadikanUtama(alamat);
    if (galat != null) _tampilkanPesan(galat, galat: true);
  }

  Future<void> _hapusAlamat(Alamat alamat) async {
    if (alamat.utama && _daftarAlamat.length > 1) {
      _tampilkanPesan(
        'Jadikan alamat lain sebagai utama sebelum menghapus alamat ini.',
        galat: true,
      );
      return;
    }

    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Hapus alamat?',
      pesan: 'Alamat "${alamat.label}" akan dihapus dari buku alamat.',
      tekstKonfirmasi: 'HAPUS',
      aksiMerah: true,
    );
    if (!yakin) return;

    final galat = await StateAlamat.hapus(alamat);
    if (galat != null) _tampilkanPesan(galat, galat: true);
  }

  List<Alamat> get _daftarTerfilter {
    switch (_filter) {
      case 'Utama':
        return _daftarAlamat.where((a) => a.utama).toList();
      case 'Rumah':
      case 'Apartemen':
      case 'Kantor':
        return _daftarAlamat.where((a) => a.label == _filter).toList();
      default:
        return _daftarAlamat;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _tampilan,
        StateAlamat.daftarNotifier,
        StateAlamat.memuatNotifier,
      ]),
      builder: (context, _) {
        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          header: HeaderNavigasi(
            judul: 'Buku alamat',
            onKembali: () => Navigator.maybePop(context),
          ),
          body: _bangunKonten(),
          bottomPanel: PrimaryPillButton(
            label: 'Tambah alamat baru',
            ikonAkhir: Icons.add_location_alt_rounded,
            onPressed: _bukaTambahAlamat,
          ),
        );
      },
    );
  }

  Widget _bangunKonten() {
    final masuk = _animasiMasuk;
    final isLoggedIn = StatePengguna.isLoggedInNotifier.value;
    final memuat = StateAlamat.memuatNotifier.value;

    if (memuat && _daftarAlamat.isEmpty) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        children: [
          const SizedBox(height: AppSpace.s16),
          for (var i = 0; i < 3; i++) ...[
            AppSkeleton.kotak(height: 150, radius: AppRadius.cardAll),
            const SizedBox(height: AppSpace.s12),
          ],
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      children: [
        FadeSlideIn(
          aktif: masuk,
          dari: const Offset(0, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Alamat pengiriman', style: AppText.h2.copyWith(fontSize: 24)),
              const SizedBox(height: AppSpace.s8),
              Text(
                'Kelola destinasi pengirimanmu untuk checkout lebih cepat.',
                style: AppText.body,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s20),

        // Filter chip
        FadeSlideIn(
          aktif: masuk,
          delay: MotionDur.staggerJudul,
          dari: const Offset(0, 12),
          child: SizedBox(
            height: AppSize.chip,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: ['Semua', 'Utama', 'Rumah', 'Apartemen', 'Kantor']
                  .map(
                    (label) => Padding(
                      padding: const EdgeInsets.only(right: AppSpace.s8),
                      child: _FilterChip(
                        label: label == 'Semua'
                            ? 'Semua (${_daftarAlamat.length})'
                            : label,
                        aktif: _filter == label,
                        onTap: () =>
                            _tampilan.perbarui(() => _filter = label),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),

        if (!isLoggedIn)
          FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 20),
            child: AppEmptyState(
              ikon: Icons.lock_outline_rounded,
              judul: 'Masuk diperlukan',
              pesan:
                  'Masuk ke akun Anda untuk melihat dan menyimpan alamat pengiriman.',
              labelAksi: 'Masuk sekarang',
              onAksi: _bukaTambahAlamat,
            ),
          )
        else if (_daftarAlamat.isEmpty)
          FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 20),
            child: AppEmptyState(
              ikon: Icons.location_off_outlined,
              judul: 'Belum ada alamat',
              pesan:
                  'Tambahkan alamat pengiriman pertamamu untuk checkout lebih cepat.',
              labelAksi: 'Tambah alamat',
              onAksi: _bukaTambahAlamat,
            ),
          )
        else
          ..._daftarTerfilter.asMap().entries.map((entry) {
            final index = entry.key;
            final alamat = entry.value;
            return FadeSlideIn(
              aktif: masuk,
              delay: MotionDur.staggerKartu * (index + 1),
              dari: const Offset(0, 20),
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s12),
                child: _bangunKartuAlamat(alamat),
              ),
            );
          }),

        if (isLoggedIn && _daftarTerfilter.isEmpty && _daftarAlamat.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s24),
            child: AppEmptyState(
              ikon: Icons.filter_alt_off_outlined,
              judul: 'Tidak ada alamat di filter ini',
              pesan: 'Coba pilih filter lain.',
            ),
          ),

        const SizedBox(height: AppSpace.s24),
        Center(
          child: Text(
            'Alamat tersimpan aman di akunmu',
            style: AppText.caption,
          ),
        ),
        const SizedBox(height: AppSpace.s24),
      ],
    );
  }

  Widget _bangunKartuAlamat(Alamat alamat) {
    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header kartu: badge + aksi utama
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s16,
              AppSpace.s16,
              AppSpace.s8,
              0,
            ),
            child: Row(
              children: [
                _BadgeAlamat(label: alamat.label, utama: alamat.utama),
                const Spacer(),
                if (!alamat.utama)
                  TextButton(
                    onPressed: () => _jadikanUtama(alamat),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s8,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('Jadikan utama', style: AppText.caption.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w700,
                    )),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s16,
              AppSpace.s12,
              AppSpace.s16,
              AppSpace.s16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alamat.nama, style: AppText.title.copyWith(fontSize: 16)),
                const SizedBox(height: AppSpace.s2),
                Text(alamat.telepon, style: AppText.caption),
                const SizedBox(height: AppSpace.s8),
                Text(
                  alamat.alamat,
                  style: AppText.body.copyWith(
                    color: AppColors.onSurface,
                    height: 1.5,
                  ),
                ),
                if (alamat.catatan.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpace.s10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.cardAll,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.sticky_note_2_outlined,
                          size: 16,
                          color: AppColors.onSurfaceMuted,
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Expanded(
                          child: Text(
                            '"${alamat.catatan}"',
                            style: AppText.caption.copyWith(height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Aksi bawah
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s8,
              vertical: AppSpace.s4,
            ),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.divider, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _ubahAlamat(alamat),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.s8,
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text('Ubah', style: AppText.title.copyWith(fontSize: 13)),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _hapusAlamat(alamat),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.s8,
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: Text('Hapus', style: AppText.title.copyWith(
                      fontSize: 13,
                      color: AppColors.danger,
                    )),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }
}

class _BadgeAlamat extends StatelessWidget {
  final String label;
  final bool utama;

  const _BadgeAlamat({required this.label, required this.utama});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (utama) ...[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s8,
              vertical: AppSpace.s4,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppRadius.pillAll,
            ),
            child: Text(
              'UTAMA',
              style: AppText.label.copyWith(
                color: AppColors.onPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s6),
        ],
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s8,
            vertical: AppSpace.s4,
          ),
          decoration: BoxDecoration(
            color: utama ? AppColors.primary : AppColors.surfaceMuted,
            borderRadius: AppRadius.pillAll,
          ),
          child: Text(
            label.toUpperCase(),
            style: AppText.label.copyWith(
              color: utama ? AppColors.onPrimary : AppColors.onSurface,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MotionDur.quick,
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        decoration: BoxDecoration(
          color: aktif ? AppColors.primary : AppColors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppText.title.copyWith(
            fontSize: 13,
            color: aktif ? AppColors.onPrimary : AppColors.onSurface,
          ),
        ),
      ),
    );
  }
}
