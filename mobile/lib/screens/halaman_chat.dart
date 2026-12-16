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
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/app_toast.dart';
import '../widgets/avatar_chat.dart';
import '../widgets/dialog_konfirmasi.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import 'halaman_pilih_teman.dart';
import 'halaman_ruang_chat.dart';
import 'halaman_tambah_teman.dart';

/// Pusat chat ME: daftar obrolan, kontak teman, dan notifikasi permintaan pertemanan.
class HalamanChat extends StatefulWidget {
  /// 0 = Chat, 1 = Teman, 2 = Notifikasi
  final int tabAwal;

  const HalamanChat({super.key, this.tabAwal = 0});

  @override
  State<HalamanChat> createState() => _HalamanChatState();
}

class _HalamanChatState extends State<HalamanChat>
    with SingleTickerProviderStateMixin {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  late final TabController _tab =
      TabController(length: 3, vsync: this, initialIndex: widget.tabAwal);

  List<PercakapanChat> _percakapan = [];
  List<ProfilChat> _teman = [];
  List<PermintaanTeman> _masuk = [];
  List<PermintaanTeman> _keluar = [];
  bool _memuat = true;
  String? _galat;
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    StateChat.versiNotifier.addListener(_muatSemua);
    StateChat.muatProfilSaya();
    _muatSemua();
    // Permintaan pertemanan dibaca saat tab Notifikasi dibuka
    _tab.addListener(() {
      if (!_tab.indexIsChanging) _tampilan.perbarui(() {});
    });
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    StateChat.versiNotifier.removeListener(_muatSemua);
    _tab.dispose();
    _tampilan.dispose();
    super.dispose();
  }

  Future<void> _muatSemua() async {
    final hasil = await Future.wait([
      LayananApi.ambilDaftarPercakapan(),
      LayananApi.ambilDaftarTeman(),
      LayananApi.ambilPermintaanTeman(),
    ]);
    if (!mounted) return;
    _tampilan.perbarui(() {
      _memuat = false;
      final [rPercakapan, rTeman, rPermintaan] = hasil;
      _galat = rPercakapan.berhasil ? null : rPercakapan.message;
      if (rPercakapan.berhasil && rPercakapan.data is List) {
        _percakapan = (rPercakapan.data as List)
            .whereType<Map>()
            .map((e) => PercakapanChat.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (rTeman.berhasil && rTeman.data is List) {
        _teman = (rTeman.data as List)
            .whereType<Map>()
            .map((e) => ProfilChat.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (rPermintaan.berhasil && rPermintaan.data is Map) {
        final d = Map<String, dynamic>.from(rPermintaan.data as Map);
        List<PermintaanTeman> baca(dynamic l) => (l is List ? l : const [])
            .whereType<Map>()
            .map((e) => PermintaanTeman.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        _masuk = baca(d['masuk']);
        _keluar = baca(d['keluar']);
      }
    });
  }

  Future<void> _segarkan() async {
    await StateChat.periksa(tampilkanNotifikasi: false);
    await _muatSemua();
  }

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
      MaterialPageRoute(builder: (_) => HalamanRuangChat(percakapan: p)),
    );
    _segarkan();
  }

  Future<void> _chatTeman(ProfilChat teman) async {
    final respon = await LayananApi.bukaPercakapanPribadi(teman.id);
    if (!mounted) return;
    if (respon.berhasil && respon.data is Map) {
      await _bukaRuang(
          PercakapanChat.fromJson(Map<String, dynamic>.from(respon.data as Map)));
    } else {
      _pesan(respon.message, galat: true);
    }
  }

  Future<void> _tambahTeman() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HalamanTambahTeman()),
    );
    _segarkan();
  }

  Future<void> _buatGrup() async {
    if (_teman.isEmpty) {
      _pesan('Tambahkan teman terlebih dahulu untuk membuat grup.');
      return;
    }
    final grup = await Navigator.push<PercakapanChat>(
      context,
      MaterialPageRoute(builder: (_) => HalamanPilihTeman(teman: _teman)),
    );
    if (grup != null && mounted) await _bukaRuang(grup);
  }

  Future<void> _prosesPermintaan(PermintaanTeman p, String aksi) async {
    final respon = switch (aksi) {
      'terima' => await LayananApi.terimaPermintaanTeman(p.id),
      'tolak' => await LayananApi.tolakPermintaanTeman(p.id),
      _ => await LayananApi.batalPermintaanTeman(p.id),
    };
    _pesan(respon.message, galat: !respon.berhasil);
    _segarkan();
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
    final respon = await LayananApi.hapusTeman(teman.id);
    _pesan(respon.message, galat: !respon.berhasil);
    _segarkan();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _tampilan,
        StateChat.permintaanMasukNotifier,
        StateChat.belumDibacaNotifier,
      ]),
      builder: (context, _) {
        return AppScaffold(
          bodyPadding: EdgeInsets.zero,
          header: Row(
            children: [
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
                    _labelTab('Chat', StateChat.belumDibacaNotifier.value),
                    _labelTab('Teman', 0),
                    _labelTab(
                      'Notifikasi',
                      StateChat.permintaanMasukNotifier.value,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _memuat
                    ? _skeletonDaftar()
                    : TabBarView(
                        controller: _tab,
                        children: [
                          _tabChat(),
                          _tabTeman(),
                          _tabNotifikasi(),
                        ],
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
                child: FotoDummy.bangunGambar(url: fotoUrl, fit: BoxFit.contain),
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
    if (_galat != null && _percakapan.isEmpty) {
      return _kosong(Icons.cloud_off_outlined, 'Chat belum dapat dimuat', _galat!,
          aksi: SecondaryPillButton(onPressed: _segarkan, label: 'Coba lagi'));
    }
    if (_percakapan.isEmpty) {
      return _kosong(
        Icons.chat_bubble_outline_rounded,
        'Belum ada obrolan',
        _teman.isEmpty
            ? 'Tambahkan teman lewat ID profil mereka, lalu mulai mengobrol.'
            : 'Pilih teman di tab Teman untuk mulai mengobrol, atau buat grup.',
        aksi: _teman.isEmpty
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
        itemCount: _percakapan.length,
        separatorBuilder: (_, _) => const Padding(
          padding: EdgeInsets.only(left: 86),
          child: Divider(height: 1, color: AppColors.divider),
        ),
        itemBuilder: (context, i) {
          final p = _percakapan[i];
          final pratinjau = p.pesanTerakhir == null
              ? (p.grup ? '${p.jumlahAnggota} anggota' : 'Mulai obrolan')
              : '${p.pesanTerakhirMilikSaya ? 'Anda: ' : (p.grup && p.pengirimTerakhir != null ? '${p.pengirimTerakhir}: ' : '')}${p.pesanTerakhir}';
          return FadeSlideIn(
            aktif: masuk,
            delay: MotionDur.staggerKartu * (i % 8),
            dari: const Offset(0, 14),
            child: _KartuPercakapan(
              percakapan: p,
              pratinjau: pratinjau,
              onTap: () => _bukaRuang(p),
              onLihatFoto: () =>
                  _tampilkanFotoProfil(p.nama, p.foto),
            ),
          );
        },
      ),
    );
  }

  // ---------------- Tab TEMAN ----------------
  Widget _kartuIdSaya() {
    return ValueListenableBuilder<ProfilChat?>(
      valueListenable: StateChat.profilSayaNotifier,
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
                  'Kontak (${_teman.length})',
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
                        Text('Tambah', style: AppText.caption.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w700,
                        )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          if (_teman.isEmpty)
            FadeSlideIn(
              aktif: masuk,
              dari: const Offset(0, 14),
              child: AppEmptyState(
                ikon: Icons.people_outline_rounded,
                judul: 'Belum ada teman',
                pesan:
                    'Ketuk "Tambah" lalu masukkan ID profil teman Anda.',
                labelAksi: 'Tambah teman',
                onAksi: _tambahTeman,
              ),
            )
          else
            ..._teman.asMap().entries.map((entry) {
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
                          onTap: () =>
                              _tampilkanFotoProfil(t.nama, t.foto),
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
                              Text(t.nama, style: AppText.title.copyWith(fontSize: 14)),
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
                            PopupMenuItem(value: 'chat', child: Text('Kirim pesan')),
                            PopupMenuItem(value: 'hapus', child: Text('Hapus teman')),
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

  // ---------------- Tab NOTIFIKASI ----------------
  Widget _tabNotifikasi() {
    if (_masuk.isEmpty && _keluar.isEmpty) {
      return _kosong(Icons.notifications_none_rounded, 'Tidak ada permintaan',
          'Permintaan pertemanan yang masuk akan muncul di sini.');
    }
    final masuk = _animasiMasuk;
    return RefreshIndicator(
      onRefresh: _segarkan,
      color: AppColors.onSurface,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        children: [
          const SizedBox(height: AppSpace.s16),
          if (_masuk.isNotEmpty) ...[
            _judulBagian('Permintaan masuk (${_masuk.length})'),
            ..._masuk.asMap().entries.map((entry) {
              final i = entry.key;
              final p = entry.value;
              return FadeSlideIn(
                aktif: masuk,
                delay: MotionDur.staggerKartu * (i % 8),
                dari: const Offset(0, 14),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s10),
                  child: _KartuPermintaanMasuk(
                    permintaan: p,
                    onTerima: () => _prosesPermintaan(p, 'terima'),
                    onTolak: () => _prosesPermintaan(p, 'tolak'),
                  ),
                ),
              );
            }),
          ],
          if (_keluar.isNotEmpty) ...[
            _judulBagian('Menunggu konfirmasi (${_keluar.length})'),
            ..._keluar.asMap().entries.map((entry) {
              final i = entry.key;
              final p = entry.value;
              return FadeSlideIn(
                aktif: masuk,
                delay: MotionDur.staggerKartu * (i % 8),
                dari: const Offset(0, 14),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s10),
                  child: SoftCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                      vertical: AppSpace.s12,
                    ),
                    child: Row(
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
                              Text(p.pelanggan.nama, style: AppText.title.copyWith(fontSize: 14)),
                              Text(p.pelanggan.kodeProfil, style: AppText.caption),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => _prosesPermintaan(p, 'batal'),
                          child: Text('Batalkan', style: AppText.caption.copyWith(
                            color: AppColors.onSurfaceMuted,
                            fontWeight: FontWeight.w600,
                          )),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: AppSpace.s24),
        ],
      ),
    );
  }

  Widget _judulBagian(String teks) => Padding(
        padding: const EdgeInsets.only(
          bottom: AppSpace.s12,
          top: AppSpace.s4,
        ),
        child: Text(teks, style: AppText.label.copyWith(color: AppColors.onSurface)),
      );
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
              child: AvatarChat(nama: p.nama, foto: p.foto, grup: p.grup, ukuran: 52),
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
                Text(
                  formatWaktuChat(p.diperbaruiPada),
                  style: AppText.caption,
                ),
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

/// Kartu permintaan pertemanan masuk dengan tombol Terima/Tolak.
class _KartuPermintaanMasuk extends StatelessWidget {
  final PermintaanTeman permintaan;
  final VoidCallback onTerima;
  final VoidCallback onTolak;

  const _KartuPermintaanMasuk({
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
                    Text(p.pelanggan.nama, style: AppText.title.copyWith(fontSize: 14)),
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
                child: SecondaryPillButton(
                  label: 'Tolak',
                  onPressed: onTolak,
                ),
              ),
              const SizedBox(width: AppSpace.s10),
              Expanded(
                child: PrimaryPillButton(
                  label: 'Terima',
                  onPressed: onTerima,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "14:05" untuk hari ini, "Kemarin", atau "12/03".
String formatWaktuChat(DateTime? waktu) {
  if (waktu == null) return '';
  final sekarang = DateTime.now();
  final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
  final tanggal = DateTime(waktu.year, waktu.month, waktu.day);
  String dua(int n) => n.toString().padLeft(2, '0');
  if (tanggal == hariIni) return '${dua(waktu.hour)}:${dua(waktu.minute)}';
  if (hariIni.difference(tanggal).inDays == 1) return 'Kemarin';
  return '${dua(waktu.day)}/${dua(waktu.month)}';
}
