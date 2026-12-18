import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_shadows.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/avatar_chat.dart';
import '../../../widgets/dialog_konfirmasi.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../data/chat_repository_impl.dart';
import '../data/pemilih_berkas_chat_impl.dart';
import '../domain/aturan_chat.dart';
import '../domain/chat_repository.dart';
import '../domain/pemilih_berkas_chat.dart';
import 'daftar_chat_controller.dart';
import 'halaman_pilih_teman.dart';
import 'halaman_ruang_chat.dart';
import 'halaman_tambah_teman.dart';

/// Pusat chat ME: daftar obrolan dan kontak teman.
class HalamanChat extends StatefulWidget {
  /// 0 = Chat, 1 = Teman
  final int tabAwal;

  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final ChatRepository repositori;
  final PemilihBerkasChat pemilih;

  const HalamanChat({
    super.key,
    this.tabAwal = 0,
    this.repositori = const ChatRepositoryImpl(),
    this.pemilih = const PemilihBerkasChatImpl(),
  });

  @override
  State<HalamanChat> createState() => _HalamanChatState();
}

class _HalamanChatState extends State<HalamanChat>
    with SingleTickerProviderStateMixin {
  late final DaftarChatController _c = DaftarChatController(
    repo: widget.repositori,
  );
  late final TabController _tab = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.tabAwal.clamp(0, 1),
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
    _tab.dispose();
    _c.dispose();
    super.dispose();
  }

  Future<void> _segarkan() => _c.segarkan();

  void _pesan(String teks, {bool galat = false}) {
    if (!mounted) return;
    AppToast.tampilkan(
      context,
      pesan: teks,
      ikon: galat ? Icons.error_outline_rounded : Icons.check_circle_rounded,
      warnaIkon: galat ? AppColors.danger : AppColors.onSurface,
    );
  }

  Future<void> _bukaRuang(PercakapanChat p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanRuangChat(
          percakapan: p,
          repositori: widget.repositori,
          pemilih: widget.pemilih,
        ),
      ),
    );
    _segarkan();
  }

  Future<void> _chatTeman(ProfilChat teman) async {
    final respon = await _c.bukaPribadi(teman);
    if (!mounted) return;
    switch (respon) {
      case Sukses(:final data):
        await _bukaRuang(data);
      case Gagal(:final pesan):
        _pesan(pesan, galat: true);
    }
  }

  Future<void> _tambahTeman() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanTambahTeman(repositori: widget.repositori),
      ),
    );
    _segarkan();
  }

  Future<void> _buatGrup() async {
    if (_c.teman.isEmpty) {
      _pesan('Tambahkan teman terlebih dahulu untuk membuat grup.');
      return;
    }
    final grup = await Navigator.push<PercakapanChat>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            HalamanPilihTeman(teman: _c.teman, repositori: widget.repositori),
      ),
    );
    if (grup != null && mounted) await _bukaRuang(grup);
  }

  Future<void> _hapusTeman(ProfilChat teman) async {
    final yakin = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Hapus teman?',
      pesan: '${teman.nama} akan dihapus dari kontak Anda.',
      tekstKonfirmasi: 'HAPUS',
      aksiMerah: true,
    );
    if (!yakin) return;
    final respon = await _c.hapusTeman(teman);
    switch (respon) {
      case Sukses(:final data):
        _pesan(data);
      case Gagal(:final pesan):
        _pesan(pesan, galat: true);
    }
    _segarkan();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _c,
        widget.repositori.permintaanMasuk,
        widget.repositori.belumDibaca,
      ]),
      builder: (context, _) {
        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          header: Row(
            children: [
              _TombolAksiHeader(
                ikon: Icons.arrow_back_rounded,
                tooltip: 'Kembali',
                onTap: () => Navigator.maybePop(context),
              ),
              const SizedBox(width: AppSpace.s12),
              Text('Chat', style: AppText.h2.copyWith(fontSize: 22)),
              const Spacer(),
              _TombolAksiHeader(
                ikon: Icons.person_add_alt_1_rounded,
                tooltip: 'Tambah teman',
                onTap: _tambahTeman,
              ),
              const SizedBox(width: AppSpace.s8),
              _TombolAksiHeader(
                ikon: Icons.group_add_outlined,
                tooltip: 'Buat grup',
                onTap: _buatGrup,
              ),
            ],
          ),
          body: Column(
            children: [
              SizedBox(
                height: 44,
                child: TabBar(
                  controller: _tab,
                  labelColor: AppColors.onSurface,
                  unselectedLabelColor: AppColors.onSurfaceMuted,
                  indicatorColor: AppColors.onSurface,
                  indicatorWeight: 2,
                  indicatorSize: TabBarIndicatorSize.label,
                  dividerColor: AppColors.divider,
                  labelStyle: AppText.title.copyWith(fontSize: 13),
                  unselectedLabelStyle: AppText.caption.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
                  tabs: [
                    _labelTab('Chat', widget.repositori.belumDibaca.value),
                    _labelTab('Teman', 0),
                  ],
                ),
              ),
              Expanded(
                child: _c.memuat
                    ? _skeletonDaftar()
                    : TabBarView(
                        controller: _tab,
                        children: [_tabChat(), _tabTeman()],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _skeletonDaftar() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      children: [
        const SizedBox(height: AppSpace.s16),
        for (var i = 0; i < 6; i++) ...[
          Row(
            children: [
              AppSkeleton.kotak(
                width: 52,
                height: 52,
                radius: AppRadius.pillAll,
              ),
              const SizedBox(width: AppSpace.s14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeleton.kotak(
                      height: 14,
                      width: 140,
                      radius: AppRadius.pillAll,
                    ),
                    const SizedBox(height: AppSpace.s8),
                    AppSkeleton.kotak(
                      height: 12,
                      width: 200,
                      radius: AppRadius.pillAll,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
        ],
      ],
    );
  }

  Widget _labelTab(String teks, int badge) => Tab(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(teks, style: AppText.title.copyWith(fontSize: 13)),
        if (badge > 0) ...[
          const SizedBox(width: AppSpace.s6),
          LencanaAngka(jumlah: badge),
        ],
      ],
    ),
  );

  Widget _kosong(IconData ikon, String judul, String sub, {Widget? aksi}) {
    return RefreshIndicator(
      onRefresh: _segarkan,
      color: AppColors.onSurface,
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.s32),
        children: [
          const SizedBox(height: AppSpace.s40),
          FadeSlideIn(
            aktif: _animasiMasuk,
            dari: const Offset(0, 16),
            child: Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: Icon(ikon, size: 32, color: AppColors.onSurfaceMuted),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(fontSize: 16),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(height: 1.5),
          ),
          if (aksi != null) ...[
            const SizedBox(height: AppSpace.s20),
            Center(child: aksi),
          ],
        ],
      ),
    );
  }

  void _tampilkanFotoProfil(String nama, String? fotoUrl) {
    if (fotoUrl == null || fotoUrl.trim().isEmpty) {
      _pesan('$nama belum memasang foto profil.');
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(AppSpace.s16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: AspectRatio(
                aspectRatio: 1,
                child: FotoDummy.bangunGambar(
                  url: fotoUrl,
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

  // ---------------- Tab CHAT ----------------
  Widget _tabChat() {
    if (_c.galat != null && _c.percakapan.isEmpty) {
      return _kosong(
        Icons.cloud_off_outlined,
        'Chat belum dapat dimuat',
        _c.galat!,
        aksi: SecondaryPillButton(onPressed: _segarkan, label: 'Coba lagi'),
      );
    }
    if (_c.percakapan.isEmpty) {
      return _kosong(
        Icons.chat_bubble_outline_rounded,
        'Belum ada obrolan',
        _c.teman.isEmpty
            ? 'Tambahkan teman lewat ID profil mereka, lalu mulai mengobrol.'
            : 'Pilih teman di tab Teman untuk mulai mengobrol, atau buat grup.',
        aksi: _c.teman.isEmpty
            ? PrimaryPillButton(
                label: 'Tambah teman',
                ikonAkhir: Icons.person_add_alt_1_rounded,
                onPressed: _tambahTeman,
              )
            : PrimaryPillButton(
                label: 'Lihat teman',
                ikonAkhir: Icons.people_outline_rounded,
                onPressed: () => _tab.animateTo(1),
              ),
      );
    }
    final masuk = _animasiMasuk;
    return RefreshIndicator(
      onRefresh: _segarkan,
      color: AppColors.onSurface,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: _c.percakapan.length,
        separatorBuilder: (_, _) => const Padding(
          padding: EdgeInsets.only(left: 86),
          child: Divider(height: 1, color: AppColors.divider),
        ),
        itemBuilder: (context, i) {
          final p = _c.percakapan[i];
          final pratinjau = AturanChat.pratinjau(p);
          return FadeSlideIn(
            aktif: masuk,
            delay: MotionDur.staggerKartu * (i % 8),
            dari: const Offset(0, 14),
            child: _KartuPercakapan(
              percakapan: p,
              pratinjau: pratinjau,
              onTap: () => _bukaRuang(p),
              onLihatFoto: () => _tampilkanFotoProfil(p.nama, p.foto),
            ),
          );
        },
      ),
    );
  }

  // ---------------- Tab TEMAN ----------------
  Widget _kartuIdSaya() {
    return ValueListenableBuilder<ProfilChat?>(
      valueListenable: widget.repositori.profilSaya,
      builder: (context, profil, _) => SoftCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s16,
          vertical: AppSpace.s12,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.badge_outlined,
              size: 18,
              color: AppColors.onSurfaceMuted,
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Row(
                children: [
                  Text('ID Anda: ', style: AppText.caption),
                  Flexible(
                    child: Text(
                      profil?.kodeProfil ?? '...',
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title.copyWith(
                        fontSize: 14,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Salin ID',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.copy_rounded,
                size: 18,
                color: AppColors.onSurfaceMuted,
              ),
              onPressed: profil == null
                  ? null
                  : () {
                      Clipboard.setData(ClipboardData(text: profil.kodeProfil));
                      _pesan('ID profil disalin: ${profil.kodeProfil}');
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabTeman() {
    final masuk = _animasiMasuk;
    return RefreshIndicator(
      onRefresh: _segarkan,
      color: AppColors.onSurface,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        children: [
          const SizedBox(height: AppSpace.s12),
          FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 14),
            child: _kartuIdSaya(),
          ),
          const SizedBox(height: AppSpace.s16),
          FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 14),
            child: Row(
              children: [
                Text(
                  'Kontak (${_c.teman.length})',
                  style: AppText.title.copyWith(fontSize: 13),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _tambahTeman,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s8,
                      vertical: AppSpace.s8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_add_alt_1_rounded,
                          size: 16,
                          color: AppColors.onSurface,
                        ),
                        const SizedBox(width: AppSpace.s4),
                        Text(
                          'Tambah',
                          style: AppText.caption.copyWith(
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          if (_c.teman.isEmpty)
            FadeSlideIn(
              aktif: masuk,
              dari: const Offset(0, 14),
              child: AppEmptyState(
                ikon: Icons.people_outline_rounded,
                judul: 'Belum ada teman',
                pesan: 'Ketuk "Tambah" lalu masukkan ID profil teman Anda.',
                labelAksi: 'Tambah teman',
                onAksi: _tambahTeman,
              ),
            )
          else
            ..._c.teman.asMap().entries.map((entry) {
              final i = entry.key;
              final t = entry.value;
              return FadeSlideIn(
                aktif: masuk,
                delay: MotionDur.staggerKartu * (i % 8),
                dari: const Offset(0, 12),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s8),
                  child: SoftCard(
                    padding: EdgeInsets.zero,
                    onTap: () => _chatTeman(t),
                    semanticLabel: 'Chat dengan ${t.nama}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s16,
                        vertical: AppSpace.s10,
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _tampilkanFotoProfil(t.nama, t.foto),
                            child: AvatarChat(
                              nama: t.nama,
                              foto: t.foto,
                              ukuran: 44,
                            ),
                          ),
                          const SizedBox(width: AppSpace.s14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.nama,
                                  style: AppText.title.copyWith(fontSize: 14),
                                ),
                                const SizedBox(height: 2),
                                Text(t.kodeProfil, style: AppText.caption),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              size: 20,
                              color: AppColors.onSurfaceMuted,
                            ),
                            onSelected: (v) =>
                                v == 'chat' ? _chatTeman(t) : _hapusTeman(t),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'chat',
                                child: Text('Kirim pesan'),
                              ),
                              PopupMenuItem(
                                value: 'hapus',
                                child: Text('Hapus teman'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: AppSpace.s24),
        ],
      ),
    );
  }
}

class _TombolAksiHeader extends StatelessWidget {
  final IconData ikon;
  final String tooltip;
  final VoidCallback onTap;

  const _TombolAksiHeader({
    required this.ikon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: AppSize.headerButton,
        height: AppSize.headerButton,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          boxShadow: AppShadows.soft,
        ),
        child: Icon(ikon, size: 20, color: AppColors.onSurface),
      ),
    );
  }
}

/// Satu baris percakapan di tab Chat.
class _KartuPercakapan extends StatelessWidget {
  final PercakapanChat percakapan;
  final String pratinjau;
  final VoidCallback onTap;
  final VoidCallback onLihatFoto;

  const _KartuPercakapan({
    required this.percakapan,
    required this.pratinjau,
    required this.onTap,
    required this.onLihatFoto,
  });

  @override
  Widget build(BuildContext context) {
    final p = percakapan;
    final adaBelum = p.belumDibaca > 0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.layar,
          vertical: AppSpace.s12,
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: p.grup ? null : onLihatFoto,
              child: AvatarChat(
                nama: p.nama,
                foto: p.foto,
                grup: p.grup,
                ukuran: 52,
              ),
            ),
            const SizedBox(width: AppSpace.s14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(
                      fontSize: 15,
                      fontWeight: adaBelum ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    pratinjau,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                      fontSize: 13,
                      color: adaBelum
                          ? AppColors.onSurface
                          : AppColors.onSurfaceMuted,
                      fontWeight: adaBelum ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatWaktuChat(p.diperbaruiPada), style: AppText.caption),
                const SizedBox(height: AppSpace.s4),
                LencanaAngka(jumlah: p.belumDibaca),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
