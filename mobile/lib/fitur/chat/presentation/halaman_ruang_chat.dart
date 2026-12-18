import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/chat.dart';
import '../../../models/produk.dart';
import '../../../theme.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/avatar_chat.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/foto_dummy.dart';
import '../data/chat_repository_impl.dart';
import '../data/pemilih_berkas_chat_impl.dart';
import '../domain/aturan_chat.dart';
import '../domain/chat_repository.dart';
import '../domain/pemilih_berkas_chat.dart';
import 'halaman_info_grup.dart';
import 'ruang_chat_controller.dart';
import 'widgets/gelembung_pesan.dart';
import 'widgets/latar_ruang_chat.dart';
import 'widgets/sheet_pilih_produk_chat.dart';

/// Ruang obrolan pribadi / grup dengan polling cepat (1,2 detik),
/// gelembung adaptif sesuai teks, lampiran foto/dokumen/link/produk, & latar fancy.
class HalamanRuangChat extends StatefulWidget {
  final PercakapanChat percakapan;

  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final ChatRepository repositori;
  final PemilihBerkasChat pemilih;

  /// Selang polling pesan; `null` mematikan polling (untuk tes).
  final Duration? intervalPolling;

  const HalamanRuangChat({
    super.key,
    required this.percakapan,
    this.repositori = const ChatRepositoryImpl(),
    this.pemilih = const PemilihBerkasChatImpl(),
    this.intervalPolling = const Duration(milliseconds: 1200),
  });

  @override
  State<HalamanRuangChat> createState() => _HalamanRuangChatState();
}

class _HalamanRuangChatState extends State<HalamanRuangChat> {
  late final RuangChatController _c = RuangChatController(
    percakapan: widget.percakapan,
    repo: widget.repositori,
    pemilih: widget.pemilih,
    intervalPolling: widget.intervalPolling,
  );
  final TextEditingController _input = TextEditingController();
  final ScrollController _gulir = ScrollController();
  final FocusNode _fokus = FocusNode();

  @override
  void initState() {
    super.initState();
    _c.onGalat = _tampilkanGalat;
    _c.mulai();
    _input.addListener(_saatInputBerubah);
    _gulir.addListener(() {
      if (_gulir.position.pixels >= _gulir.position.maxScrollExtent - 80) {
        _c.muatLama();
      }
    });
  }

  @override
  void dispose() {
    _input.removeListener(_saatInputBerubah);
    _input.dispose();
    _fokus.dispose();
    _gulir.dispose();
    _c.dispose();
    super.dispose();
  }

  void _saatInputBerubah() =>
      _c.saatInputBerubah(_input.text, _input.selection.baseOffset);

  void _pilihTag(ProfilChat a) {
    final hasil = _c.pilihTag(a, _input.text, _input.selection.baseOffset);
    if (hasil == null) return;
    _input.value = TextEditingValue(
      text: hasil.teks,
      selection: TextSelection.collapsed(offset: hasil.kursor),
    );
  }

  void _balasPesan(PesanChat p) {
    if (_c.balasPesan(p)) _fokus.requestFocus();
  }

  Future<void> _menuPesan(PesanChat p) async {
    if (p.sistem || p.sedangDikirim) return;
    final aksi = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!p.dihapus)
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: const Text('Balas'),
                onTap: () => Navigator.pop(ctx, 'balas'),
              ),
            if (!p.dihapus && p.isi.trim().isNotEmpty)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Salin'),
                onTap: () => Navigator.pop(ctx, 'salin'),
              ),
            if (_c.bolehHapus(p))
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Hapus untuk semua',
                  style: TextStyle(color: AppColors.danger),
                ),
                onTap: () => Navigator.pop(ctx, 'hapus'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || aksi == null) return;
    switch (aksi) {
      case 'balas':
        _balasPesan(p);
      case 'salin':
        await Clipboard.setData(ClipboardData(text: p.isi));
        if (!mounted) return;
        AppToast.tampilkan(
          context,
          pesan: 'Pesan disalin',
          ikon: Icons.copy_rounded,
        );
      case 'hapus':
        await _hapusPesan(p);
    }
  }

  Future<void> _hapusPesan(PesanChat p) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus pesan?'),
        content: const Text(
          'Pesan akan dihapus untuk semua anggota percakapan dan tidak dapat dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    await _c.hapusPesan(p);
  }

  Future<void> _kirim() async {
    final isi = _input.text.trim();
    if (isi.isEmpty || _c.mengirim) return;
    _input.clear();
    final berhasil = await _c.kirimTeks(isi);
    if (!berhasil && mounted) _input.text = isi;
  }

  Future<void> _kirimFoto(SumberFoto sumber) => _c.kirimFoto(sumber);

  Future<void> _kirimDokumen() => _c.kirimDokumen();

  Future<void> _pilihDanKirimProduk() async {
    final daftarProduk = await _c.muatProduk();
    if (!mounted) return;

    final dipilih = await showModalBottomSheet<Produk>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.panel),
        ),
      ),
      builder: (ctx) => SheetPilihProdukChat(daftar: daftarProduk),
    );

    if (dipilih == null || !mounted) return;
    await _c.kirimProduk(dipilih);
  }

  void _bukaMenuLampiran() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.panel),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s12,
            AppSpace.s20,
            AppSpace.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.pillAll,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _opsiLampiran(
                    icon: Icons.photo_library_outlined,
                    warna: const Color(0xFF0284C7),
                    label: 'Galeri Foto',
                    onTap: () {
                      Navigator.pop(ctx);
                      _kirimFoto(SumberFoto.galeri);
                    },
                  ),
                  _opsiLampiran(
                    icon: Icons.photo_camera_outlined,
                    warna: const Color(0xFFD97706),
                    label: 'Kamera',
                    onTap: () {
                      Navigator.pop(ctx);
                      _kirimFoto(SumberFoto.kamera);
                    },
                  ),
                  _opsiLampiran(
                    icon: Icons.description_outlined,
                    warna: const Color(0xFF7C3AED),
                    label: 'Dokumen',
                    onTap: () {
                      Navigator.pop(ctx);
                      _kirimDokumen();
                    },
                  ),
                  _opsiLampiran(
                    icon: Icons.checkroom_outlined,
                    warna: const Color(0xFF059669),
                    label: 'Produk ME',
                    onTap: () {
                      Navigator.pop(ctx);
                      _pilihDanKirimProduk();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _opsiLampiran({
    required IconData icon,
    required Color warna,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: warna.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: warna, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: TemaAplikasi.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _tampilkanFotoProfilTeman() {
    final foto = _c.percakapan.foto;
    if (foto == null || foto.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_c.percakapan.nama} belum memasang foto profil.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _tampilkanViewerGambar(foto);
  }

  void _tampilkanViewerGambar(String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(14),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: FotoDummy.bangunGambar(url: url, fit: BoxFit.contain),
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

  void _tampilkanGalat(String pesan) {
    AppToast.tampilkan(
      context,
      pesan: pesan,
      ikon: Icons.error_outline_rounded,
      warnaIkon: AppColors.danger,
    );
  }

  Future<void> _bukaInfo() async {
    if (!_c.percakapan.grup) return;
    final keluar = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanInfoGrup(
          percakapan: _c.percakapan,
          repositori: widget.repositori,
          pemilih: widget.pemilih,
        ),
      ),
    );
    if (!mounted) return;
    if (keluar == true) {
      Navigator.pop(context);
    } else {
      _c.muatDetail();
      _c.muatBaru();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final urutan = _c.pesan.reversed.toList();
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: AppColors.surface,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: Stack(
              children: [
                // Background Fancy Roomchat (Gradien hangat + pola geometris halus)
                Positioned.fill(
                  child: LatarRoomChat(url: _c.percakapan.latarUrl),
                ),
                // Area status bar (baterai, sinyal) berwarna solid, senada header.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: MediaQuery.paddingOf(context).top,
                  child: const ColoredBox(color: AppColors.surface),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _bangunHeader(),
                      Expanded(
                        child: _c.memuat
                            ? const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: TemaAplikasi.primary,
                                ),
                              )
                            : _c.pesan.isEmpty
                            ? const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 40,
                                      color: TemaAplikasi.mutedGray,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Belum ada pesan',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Kirim teks, foto, dokumen, atau bagikan produk ME.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: TemaAplikasi.secondary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                controller: _gulir,
                                reverse: true,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                itemCount: urutan.length,
                                itemBuilder: (context, i) {
                                  final p = urutan[i];
                                  final berikutnya = i + 1 < urutan.length
                                      ? urutan[i + 1]
                                      : null;
                                  final tampilNama =
                                      _c.percakapan.grup &&
                                      !p.milikSaya &&
                                      !p.sistem &&
                                      (berikutnya == null ||
                                          berikutnya.pengirim?.id !=
                                              p.pengirim?.id ||
                                          berikutnya.sistem);
                                  final gelembung = GelembungPesan(
                                    pesan: p,
                                    tampilNama: tampilNama,
                                    onKlikGambar: _tampilkanViewerGambar,
                                    statusKirim: _c.statusKirim(p),
                                    sayaId: _c.sayaId,
                                    onLongPress: () => _menuPesan(p),
                                    onBalas: () => _balasPesan(p),
                                  );
                                  if (berikutnya == null ||
                                      !AturanChat.hariSama(
                                        berikutnya.dibuatPada,
                                        p.dibuatPada,
                                      )) {
                                    return Column(
                                      children: [
                                        PenandaTanggal(waktu: p.dibuatPada),
                                        gelembung,
                                      ],
                                    );
                                  }
                                  return gelembung;
                                },
                              ),
                      ),
                      _bangunInput(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Header ruang chat: tombol kembali, avatar + nama, info grup.
  Widget _bangunHeader() {
    return Container(
      height: AppSize.header + AppSpace.s8,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.divider, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          CircleIconButton(
            ikon: Icons.arrow_back_rounded,
            tooltip: 'Kembali',
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppSpace.s8),
          GestureDetector(
            onTap: _c.percakapan.grup ? _bukaInfo : _tampilkanFotoProfilTeman,
            child: AvatarChat(
              nama: _c.percakapan.nama,
              foto: _c.percakapan.foto,
              grup: _c.percakapan.grup,
              ukuran: 38,
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: GestureDetector(
              onTap: _c.percakapan.grup ? _bukaInfo : _tampilkanFotoProfilTeman,
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _c.percakapan.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(fontSize: 15),
                  ),
                  Text(
                    _c.teksMengetik ??
                        (_c.percakapan.grup
                            ? '${_c.percakapan.jumlahAnggota} anggota'
                            : 'Ketuk untuk lihat profil'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      fontSize: 11,
                      color: _c.teksMengetik != null ? AppColors.info : null,
                      fontStyle: _c.teksMengetik != null
                          ? FontStyle.italic
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_c.percakapan.grup)
            CircleIconButton(
              ikon: Icons.info_outline_rounded,
              tooltip: 'Info grup',
              onTap: _bukaInfo,
            ),
        ],
      ),
    );
  }

  Widget _bangunInput() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _bangunDaftarTag(),
        _bangunBilahBalasan(),
        _bangunBarisInput(),
      ],
    );
  }

  Widget _bangunDaftarTag() {
    final kandidat = _c.kandidatTag;
    if (kandidat.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
      ),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          for (final a in kandidat)
            ListTile(
              dense: true,
              leading: AvatarChat(nama: a.nama, foto: a.foto, ukuran: 32),
              title: Text(a.nama, style: AppText.title.copyWith(fontSize: 14)),
              onTap: () => _pilihTag(a),
            ),
        ],
      ),
    );
  }

  Widget _bangunBilahBalasan() {
    final b = _c.balas;
    if (b == null) return const SizedBox.shrink();
    final ringkas = BalasanChat(
      id: b.id,
      jenis: b.jenis,
      isi: b.isi,
      dihapus: b.dihapus,
    ).ringkas;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s12,
        AppSpace.s8,
        AppSpace.s4,
        AppSpace.s8,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
      ),
      child: Row(
        children: [
          Container(width: 3, height: 34, color: AppColors.primary),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.milikSaya ? 'Anda' : (b.pengirim?.nama ?? 'Pengguna ME'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  ringkas,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Batalkan balasan',
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: () => _c.batalkanBalasan(),
          ),
        ],
      ),
    );
  }

  Widget _bangunBarisInput() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s8,
          AppSpace.s8,
          AppSpace.s10,
          AppSpace.s8,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Kirim Foto, Dokumen, atau Produk',
              onPressed: _bukaMenuLampiran,
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                color: AppColors.onSurface,
                size: 26,
              ),
            ),
            Expanded(
              child: TextField(
                controller: _input,
                focusNode: _fokus,
                minLines: 1,
                maxLines: 5,
                maxLength: 2000,
                style: AppText.body.copyWith(
                  fontSize: 15,
                  height: 1.35,
                  color: AppColors.onSurface,
                ),
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _kirim(),
                decoration: InputDecoration(
                  hintText: 'Tulis pesan atau tempel link…',
                  hintStyle: AppText.caption.copyWith(fontSize: 14),
                  counterText: '',
                  filled: true,
                  fillColor: AppColors.surfaceMuted,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s16,
                    vertical: AppSpace.s12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.pillAll,
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.pillAll,
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.pillAll,
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            SizedBox(
              width: AppSize.headerButton,
              height: AppSize.headerButton,
              child: IconButton.filled(
                tooltip: 'Kirim',
                style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                icon: const Icon(
                  Icons.arrow_upward_rounded,
                  color: AppColors.onPrimary,
                  size: 22,
                ),
                onPressed: _kirim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
