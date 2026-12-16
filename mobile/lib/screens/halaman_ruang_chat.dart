import 'dart:async';
import 'dart:io' show File;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/chat.dart';
import '../models/produk.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_chat.dart';
import '../theme.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/avatar_chat.dart';
import '../widgets/circle_icon_button.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import 'halaman_chat.dart' show formatWaktuChat;
import 'halaman_pilih_teman.dart';
import 'halaman_rincian_produk.dart';

/// Ruang obrolan pribadi / grup dengan polling cepat (1,2 detik),
/// gelembung adaptif sesuai teks, lampiran foto/dokumen/link/produk, & latar fancy.
class HalamanRuangChat extends StatefulWidget {
  final PercakapanChat percakapan;
  const HalamanRuangChat({super.key, required this.percakapan});

  @override
  State<HalamanRuangChat> createState() => _HalamanRuangChatState();
}

class _HalamanRuangChatState extends State<HalamanRuangChat> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final TextEditingController _input = TextEditingController();
  final ScrollController _gulir = ScrollController();

  late PercakapanChat _percakapan = widget.percakapan;
  final List<PesanChat> _pesan = [];
  bool _memuat = true;
  bool _memuatLama = false;
  bool _sedangPolling = false;
  bool _habis = false;
  bool _mengirim = false;
  Timer? _timer;

  int get _idTerakhir =>
      _pesan.where((p) => !p.sedangDikirim).fold(0, (m, p) => p.id > m ? p.id : m);

  @override
  void initState() {
    super.initState();
    StateChat.percakapanAktifId = _percakapan.id;
    _muatAwal();
    _timer = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => _muatBaru(),
    );
    _gulir.addListener(() {
      if (_gulir.position.pixels >= _gulir.position.maxScrollExtent - 80) {
        _muatLama();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (StateChat.percakapanAktifId == _percakapan.id) {
      StateChat.percakapanAktifId = null;
    }
    StateChat.periksa(tampilkanNotifikasi: false);
    _input.dispose();
    _gulir.dispose();
    _tampilan.dispose();
    super.dispose();
  }

  List<PesanChat> _baca(dynamic data) => (data is List ? data : const [])
      .whereType<Map>()
      .map((e) => PesanChat.fromJson(Map<String, dynamic>.from(e)))
      .toList();

  Future<void> _muatAwal() async {
    final respon = await LayananApi.ambilPesanChat(_percakapan.id);
    if (!mounted) return;
    _tampilan.perbarui(() {
      _memuat = false;
      if (respon.berhasil) {
        final daftar = _baca(respon.data);
        _pesan
          ..clear()
          ..addAll(daftar);
        _habis = daftar.length < 50;
      }
    });
    if (_percakapan.grup) _muatDetail();
  }

  Future<void> _muatBaru() async {
    if (_memuat || _sedangPolling) return;
    _sedangPolling = true;
    try {
      final respon = await LayananApi.ambilPesanChat(
        _percakapan.id,
        setelahId: _idTerakhir,
      );
      if (!mounted || !respon.berhasil) return;
      final baru =
          _baca(respon.data).where((b) => !_pesan.any((p) => p.id == b.id)).toList();
      if (baru.isEmpty) return;
      _tampilan.perbarui(() => _pesan.addAll(baru));
      if (_percakapan.grup && baru.any((p) => p.sistem)) _muatDetail();
    } finally {
      _sedangPolling = false;
    }
  }

  Future<void> _muatLama() async {
    if (_memuatLama || _habis || _pesan.isEmpty) return;
    _memuatLama = true;
    final respon = await LayananApi.ambilPesanChat(
      _percakapan.id,
      sebelumId: _pesan.first.id,
    );
    _memuatLama = false;
    if (!mounted || !respon.berhasil) return;
    final lama = _baca(respon.data);
    _tampilan.perbarui(() {
      _pesan.insertAll(0, lama);
      _habis = lama.length < 50;
    });
  }

  Future<void> _muatDetail() async {
    final respon = await LayananApi.ambilDetailPercakapan(_percakapan.id);
    if (!mounted || !respon.berhasil || respon.data is! Map) return;
    _tampilan.perbarui(() {
      _percakapan =
          PercakapanChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
    });
  }

  Future<void> _kirim() async {
    final isi = _input.text.trim();
    if (isi.isEmpty || _mengirim) return;
    _input.clear();

    final sementara = PesanChat(
      id: -DateTime.now().microsecondsSinceEpoch,
      percakapanId: _percakapan.id,
      jenis: 'teks',
      isi: isi,
      milikSaya: true,
      dibuatPada: DateTime.now(),
      sedangDikirim: true,
    );
    _tampilan.perbarui(() {
      _mengirim = true;
      _pesan.add(sementara);
    });

    final respon = await LayananApi.kirimPesanChat(_percakapan.id, isi);
    if (!mounted) return;
    _tampilan.perbarui(() {
      _mengirim = false;
      _pesan.remove(sementara);
      if (respon.berhasil && respon.data is Map) {
        final terkirim =
            PesanChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
        if (!_pesan.any((p) => p.id == terkirim.id)) _pesan.add(terkirim);
      }
    });
    if (!respon.berhasil) {
      _input.text = isi;
      _tampilkanGalat(respon.message);
    }
  }

  Future<void> _kirimFoto(ImageSource sumber) async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: sumber,
      imageQuality: 82,
      maxWidth: 1400,
    );
    if (xfile == null || !mounted) return;

    final bytes = await xfile.readAsBytes();
    final sementara = PesanChat(
      id: -DateTime.now().microsecondsSinceEpoch,
      percakapanId: _percakapan.id,
      jenis: 'gambar',
      isi: 'Mengirim foto...',
      milikSaya: true,
      dibuatPada: DateTime.now(),
      sedangDikirim: true,
    );
    _tampilan.perbarui(() => _pesan.add(sementara));

    final respon = await LayananApi.kirimLampiranChat(
      _percakapan.id,
      jenis: 'gambar',
      bytes: bytes,
      filename: xfile.name.isNotEmpty ? xfile.name : 'foto.jpg',
    );
    if (!mounted) return;
    _tampilan.perbarui(() {
      _pesan.remove(sementara);
      if (respon.berhasil && respon.data is Map) {
        final terkirim =
            PesanChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
        if (!_pesan.any((p) => p.id == terkirim.id)) _pesan.add(terkirim);
      }
    });
    if (!respon.berhasil) _tampilkanGalat(respon.message);
  }

  Future<void> _kirimDokumen() async {
    final hasil = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'zip', 'rar', 'csv'],
    );
    if (hasil.isEmpty || !mounted) return;
    final file = hasil.first;
    final bytes = file.path != null ? await File(file.path!).readAsBytes() : null;
    if (bytes == null) {
      _tampilkanGalat('File tidak dapat dibaca.');
      return;
    }

    final sementara = PesanChat(
      id: -DateTime.now().microsecondsSinceEpoch,
      percakapanId: _percakapan.id,
      jenis: 'dokumen',
      isi: file.name,
      namaLampiran: file.name,
      ukuranLampiran: bytes.length,
      milikSaya: true,
      dibuatPada: DateTime.now(),
      sedangDikirim: true,
    );
    _tampilan.perbarui(() => _pesan.add(sementara));

    final respon = await LayananApi.kirimLampiranChat(
      _percakapan.id,
      jenis: 'dokumen',
      bytes: bytes,
      filename: file.name,
      isi: file.name,
    );
    if (!mounted) return;
    _tampilan.perbarui(() {
      _pesan.remove(sementara);
      if (respon.berhasil && respon.data is Map) {
        final terkirim =
            PesanChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
        if (!_pesan.any((p) => p.id == terkirim.id)) _pesan.add(terkirim);
      }
    });
    if (!respon.berhasil) _tampilkanGalat(respon.message);
  }

  Future<void> _pilihDanKirimProduk() async {
    final responProduk = await LayananApi.ambilProduk();
    if (!mounted) return;
    final rawList = responProduk.data is List ? responProduk.data as List : const [];
    final daftarProduk = rawList
        .whereType<Map>()
        .map((e) => Produk.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final dipilih = await showModalBottomSheet<Produk>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.panel)),
      ),
      builder: (ctx) => _SheetPilihProdukChat(daftar: daftarProduk),
    );

    if (dipilih == null || !mounted) return;

    final sementara = PesanChat(
      id: -DateTime.now().microsecondsSinceEpoch,
      percakapanId: _percakapan.id,
      jenis: 'produk',
      isi: 'Membagikan produk: ${dipilih.nama}',
      produkId: dipilih.id,
      produk: ProdukChat(
        id: dipilih.id,
        nama: dipilih.nama,
        harga: dipilih.harga,
        kategori: dipilih.kategori,
        merek: dipilih.merek,
        gambarUrl: dipilih.fotoUrl,
      ),
      milikSaya: true,
      dibuatPada: DateTime.now(),
      sedangDikirim: true,
    );
    _tampilan.perbarui(() => _pesan.add(sementara));

    final respon = await LayananApi.kirimPesanChat(
      _percakapan.id,
      'Membagikan produk: ${dipilih.nama}',
      jenis: 'produk',
      produkId: dipilih.id,
    );
    if (!mounted) return;
    _tampilan.perbarui(() {
      _pesan.remove(sementara);
      if (respon.berhasil && respon.data is Map) {
        final terkirim =
            PesanChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
        if (!_pesan.any((p) => p.id == terkirim.id)) _pesan.add(terkirim);
      }
    });
    if (!respon.berhasil) _tampilkanGalat(respon.message);
  }

  void _bukaMenuLampiran() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.panel)),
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
                      _kirimFoto(ImageSource.gallery);
                    },
                  ),
                  _opsiLampiran(
                    icon: Icons.photo_camera_outlined,
                    warna: const Color(0xFFD97706),
                    label: 'Kamera',
                    onTap: () {
                      Navigator.pop(ctx);
                      _kirimFoto(ImageSource.camera);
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
    final foto = _percakapan.foto;
    if (foto == null || foto.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_percakapan.nama} belum memasang foto profil.'),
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
    if (!_percakapan.grup) return;
    final keluar = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => HalamanInfoGrup(percakapan: _percakapan)),
    );
    if (!mounted) return;
    if (keluar == true) {
      Navigator.pop(context);
    } else {
      _muatDetail();
      _muatBaru();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        final urutan = _pesan.reversed.toList();
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              // Background Fancy Roomchat (Gradien hangat + pola geometris halus)
              const Positioned.fill(child: _LatarRoomChatFancy()),
              SafeArea(
                child: Column(
                  children: [
                    _bangunHeader(),
                    Expanded(
                    child: _memuat
                        ? const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: TemaAplikasi.primary,
                            ),
                          )
                        : _pesan.isEmpty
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
                                  final berikutnya =
                                      i + 1 < urutan.length ? urutan[i + 1] : null;
                                  final tampilNama = _percakapan.grup &&
                                      !p.milikSaya &&
                                      !p.sistem &&
                                      (berikutnya == null ||
                                          berikutnya.pengirim?.id != p.pengirim?.id ||
                                          berikutnya.sistem);
                                  final gelembung = _GelembungPesan(
                                    pesan: p,
                                    tampilNama: tampilNama,
                                    onKlikGambar: _tampilkanViewerGambar,
                                  );
                                  if (berikutnya == null ||
                                      !_hariSama(berikutnya.dibuatPada, p.dibuatPada)) {
                                    return Column(
                                      children: [
                                        _PenandaTanggal(waktu: p.dibuatPada),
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
        border: Border(bottom: BorderSide(color: AppColors.divider, width: 0.5)),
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
            onTap: _percakapan.grup ? _bukaInfo : _tampilkanFotoProfilTeman,
            child: AvatarChat(
              nama: _percakapan.nama,
              foto: _percakapan.foto,
              grup: _percakapan.grup,
              ukuran: 38,
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: GestureDetector(
              onTap: _percakapan.grup ? _bukaInfo : _tampilkanFotoProfilTeman,
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _percakapan.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(fontSize: 15),
                  ),
                  Text(
                    _percakapan.grup
                        ? '${_percakapan.jumlahAnggota} anggota'
                        : 'Ketuk untuk lihat profil',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
          if (_percakapan.grup)
            CircleIconButton(
              ikon: Icons.info_outline_rounded,
              tooltip: 'Info grup',
              onTap: _bukaInfo,
            ),
        ],
      ),
    );
  }

  static bool _hariSama(DateTime? a, DateTime? b) =>
      a != null && b != null && a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _bangunInput() {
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
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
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

/// Latar belakang roomchat bernuansa hangat + pola geometris atelier halus.
class _LatarRoomChatFancy extends StatelessWidget {
  const _LatarRoomChatFancy();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF9F6F0), Color(0xFFEDE4D5)],
        ),
      ),
      child: CustomPaint(painter: _PelukisPolaFancy()),
    );
  }
}

class _PelukisPolaFancy extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final garis = Paint()
      ..color = const Color(0x148B7355)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final titik = Paint()
      ..color = const Color(0x188B7355)
      ..style = PaintingStyle.fill;

    const jarak = 52.0;
    for (double y = 0; y < size.height + jarak; y += jarak) {
      for (double x = 0; x < size.width + jarak; x += jarak) {
        final offsetX = ((y ~/ jarak).isOdd) ? jarak / 2 : 0.0;
        final cx = x + offsetX;
        final cy = y;
        final path = Path()
          ..moveTo(cx, cy - 10)
          ..lineTo(cx + 10, cy)
          ..lineTo(cx, cy + 10)
          ..lineTo(cx - 10, cy)
          ..close();
        canvas.drawPath(path, garis);
        canvas.drawCircle(Offset(cx, cy), 1.6, titik);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Penanda tanggal ("Hari ini", "Kemarin", "12 Mar 2026") di antara pesan.
class _PenandaTanggal extends StatelessWidget {
  final DateTime? waktu;
  const _PenandaTanggal({required this.waktu});

  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String get _teks {
    final w = waktu;
    if (w == null) return '';
    final n = DateTime.now();
    final hariIni = DateTime(n.year, n.month, n.day);
    final selisih = hariIni.difference(DateTime(w.year, w.month, w.day)).inDays;
    if (selisih == 0) return 'Hari ini';
    if (selisih == 1) return 'Kemarin';
    return '${w.day} ${_bulan[w.month - 1]} ${w.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (waktu == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s12,
          vertical: AppSpace.s4,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.78),
          borderRadius: AppRadius.pillAll,
        ),
        child: Text(_teks, style: AppText.caption.copyWith(fontSize: 11)),
      ),
    );
  }
}

class _GelembungPesan extends StatelessWidget {
  final PesanChat pesan;
  final bool tampilNama;
  final void Function(String url) onKlikGambar;

  const _GelembungPesan({
    required this.pesan,
    required this.tampilNama,
    required this.onKlikGambar,
  });

  static final RegExp _regexUrl = RegExp(r'(https?://[^\s]+)', caseSensitive: false);

  @override
  Widget build(BuildContext context) {
    if (pesan.sistem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s14,
              vertical: AppSpace.s6,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.85),
              borderRadius: AppRadius.cardAll,
            ),
            child: Text(
              pesan.isi,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                fontSize: 12,
                height: 1.35,
                color: AppColors.onSurfaceMuted,
              ),
            ),
          ),
        ),
      );
    }

    final milik = pesan.milikSaya;
    final warnaTeks = milik ? AppColors.onPrimary : AppColors.onSurface;
    final warnaWaktu = milik
        ? AppColors.onPrimary.withValues(alpha: 0.7)
        : AppColors.onSurfaceMuted;

    return Align(
      alignment: milik ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        child: IntrinsicWidth(
          child: Container(
            margin: EdgeInsets.only(top: tampilNama ? 10 : 3, bottom: 3),
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s12,
              AppSpace.s8,
              AppSpace.s12,
              AppSpace.s6,
            ),
            decoration: BoxDecoration(
              color: milik ? AppColors.primary : AppColors.surface,
              border: milik
                  ? null
                  : Border.all(color: AppColors.divider),
              boxShadow: milik
                  ? null
                  : AppShadows.soft,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(AppRadius.card),
                topRight: const Radius.circular(AppRadius.card),
                bottomLeft:
                    Radius.circular(milik ? AppRadius.card : AppSpace.s6),
                bottomRight:
                    Radius.circular(milik ? AppSpace.s6 : AppRadius.card),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tampilNama)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s4),
                    child: Text(
                      pesan.pengirim?.nama ?? 'Pengguna ME',
                      style: AppText.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                  ),
                _bangunIsiPesan(context, warnaTeks),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Text(
                      formatWaktuChat(pesan.dibuatPada),
                      style: TextStyle(fontSize: 10.5, color: warnaWaktu),
                    ),
                    if (milik) ...[
                      const SizedBox(width: 4),
                      Icon(
                        pesan.sedangDikirim ? Icons.schedule : Icons.done_all_rounded,
                        size: 13.5,
                        color: warnaWaktu,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bangunIsiPesan(BuildContext context, Color warnaTeks) {
    if (pesan.jenis == 'gambar' && pesan.lampiranUrl != null) {
      return GestureDetector(
        onTap: () => onKlikGambar(pesan.lampiranUrl!),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 210,
            height: 210,
            child: FotoDummy.bangunGambar(
              url: pesan.lampiranUrl!,
              fit: BoxFit.cover,
            ),
          ),
        ),
      );
    }

    if (pesan.jenis == 'dokumen') {
      final ukuranKb = pesan.ukuranLampiran != null
          ? '${(pesan.ukuranLampiran! / 1024).ceil()} KB'
          : 'Dokumen';
      return InkWell(
        onTap: pesan.lampiranUrl == null
            ? null
            : () => launchUrl(
                  Uri.parse(pesan.lampiranUrl!),
                  mode: LaunchMode.externalApplication,
                ),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s10),
          decoration: BoxDecoration(
            color: pesan.milikSaya
                ? AppColors.primary.withValues(alpha: 0.15)
                : AppColors.surfaceMuted,
            borderRadius: AppRadius.thumbAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.insert_drive_file_rounded, color: warnaTeks, size: 26),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pesan.namaLampiran ?? pesan.isi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: warnaTeks,
                      ),
                    ),
                    Text(
                      ukuranKb,
                      style: TextStyle(
                        fontSize: 11,
                        color: warnaTeks.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (pesan.jenis == 'produk' && pesan.produk != null) {
      final prod = pesan.produk!;
      return InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HalamanRincianProduk(produkId: prod.id),
            ),
          );
        },
        child: Container(
          width: 220,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.thumbAll,
            border: Border.all(color: AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (prod.gambarUrl != null)
                SizedBox(
                  height: 125,
                  width: double.infinity,
                  child: FotoDummy.bangunGambar(
                    url: prod.gambarUrl!,
                    fit: BoxFit.cover,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (prod.kategori.isNotEmpty)
                      Text(
                        prod.kategori.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    Text(
                      prod.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatRupiah(prod.harga),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Teks biasa dengan deteksi link otomatis
    final spans = <InlineSpan>[];
    int indeksTerakhir = 0;
    for (final match in _regexUrl.allMatches(pesan.isi)) {
      if (match.start > indeksTerakhir) {
        spans.add(TextSpan(text: pesan.isi.substring(indeksTerakhir, match.start)));
      }
      final url = match.group(0)!;
      spans.add(
        TextSpan(
          text: url,
          style: TextStyle(
            color: pesan.milikSaya ? const Color(0xFFFDE68A) : const Color(0xFF0284C7),
            decoration: TextDecoration.underline,
            fontWeight: FontWeight.w500,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
            },
        ),
      );
      indeksTerakhir = match.end;
    }
    if (indeksTerakhir < pesan.isi.length) {
      spans.add(TextSpan(text: pesan.isi.substring(indeksTerakhir)));
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: 14.5, height: 1.38, color: warnaTeks),
        children: spans,
      ),
    );
  }
}

class _SheetPilihProdukChat extends StatefulWidget {
  final List<Produk> daftar;
  const _SheetPilihProdukChat({required this.daftar});

  @override
  State<_SheetPilihProdukChat> createState() => _SheetPilihProdukChatState();
}

class _SheetPilihProdukChatState extends State<_SheetPilihProdukChat> {
  String _kataKunci = '';

  @override
  Widget build(BuildContext context) {
    final tersaring = _kataKunci.trim().isEmpty
        ? widget.daftar
        : widget.daftar
            .where((p) => p.nama.toLowerCase().contains(_kataKunci.toLowerCase()))
            .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
                const SizedBox(height: AppSpace.s12),
                Text(
                  'Bagikan Produk Katalog ME',
                  style: AppText.h2.copyWith(fontSize: 17),
                ),
                const SizedBox(height: AppSpace.s10),
                TextField(
                  onChanged: (v) => setState(() => _kataKunci = v),
                  style: AppText.body.copyWith(color: AppColors.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Cari baju atau aksesori…',
                    hintStyle: AppText.caption,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.onSurfaceMuted,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceMuted,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                      vertical: AppSpace.s12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.cardAll,
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: scrollCtrl,
              itemCount: tersaring.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.divider),
              itemBuilder: (_, i) {
                final p = tersaring[i];
                return ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: FotoDummy.bangunGambar(url: p.fotoUrl, fit: BoxFit.cover),
                    ),
                  ),
                  title: Text(
                    p.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(fontSize: 14),
                  ),
                  subtitle: Text(
                    formatRupiah(p.harga),
                    style: AppText.title.copyWith(
                      fontSize: 13,
                      color: AppColors.onSurface,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.send_rounded,
                    size: 18,
                    color: AppColors.onSurface,
                  ),
                  onTap: () => Navigator.pop(ctx, p),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Info grup: daftar anggota, tambah anggota (admin) dari kontak teman, dan keluar grup.
/// Mengembalikan `true` bila pengguna keluar dari grup.
class HalamanInfoGrup extends StatefulWidget {
  final PercakapanChat percakapan;
  const HalamanInfoGrup({super.key, required this.percakapan});

  @override
  State<HalamanInfoGrup> createState() => _HalamanInfoGrupState();
}

class _HalamanInfoGrupState extends State<HalamanInfoGrup> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  late PercakapanChat _grup = widget.percakapan;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final respon = await LayananApi.ambilDetailPercakapan(_grup.id);
    if (!mounted || !respon.berhasil || respon.data is! Map) return;
    _tampilan.perbarui(
      () => _grup = PercakapanChat.fromJson(Map<String, dynamic>.from(respon.data as Map)),
    );
  }

  Future<void> _tambahAnggota() async {
    final respon = await LayananApi.ambilDaftarTeman();
    if (!mounted) return;
    final teman = (respon.data is List ? respon.data as List : const [])
        .whereType<Map>()
        .map((e) => ProfilChat.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final hasil = await Navigator.push<PercakapanChat>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanPilihTeman(
          teman: teman,
          grupId: _grup.id,
          sudahAnggota: _grup.anggota.map((a) => a.id).toSet(),
        ),
      ),
    );
    if (hasil != null && mounted) _tampilan.perbarui(() => _grup = hasil);
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari grup?'),
        content: Text('Anda tidak akan menerima pesan dari "${_grup.nama}" lagi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('BATAL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('KELUAR')),
        ],
      ),
    );
    if (yakin != true) return;
    final respon = await LayananApi.keluarGrup(_grup.id);
    if (!mounted) return;
    if (respon.berhasil) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(respon.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) => AppScaffold(
        header: HeaderNavigasi(
          judul: 'Info grup',
          onKembali: () => Navigator.pop(context),
        ),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: AppSpace.s16),
            SoftCard(
              padding: const EdgeInsets.all(AppSpace.s24),
              child: Column(
                children: [
                  AvatarChat(nama: _grup.nama, grup: true, ukuran: 72),
                  const SizedBox(height: AppSpace.s12),
                  Text(_grup.nama, style: AppText.h2.copyWith(fontSize: 20)),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    '${_grup.anggota.length} anggota',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: Row(
                children: [
                  Text('Anggota', style: AppText.title.copyWith(fontSize: 13)),
                  const Spacer(),
                  if (_grup.sayaAdmin)
                    GestureDetector(
                      onTap: _tambahAnggota,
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
            ..._grup.anggota.map(
              (a) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.layar,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s8),
                  child: SoftCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                      vertical: AppSpace.s10,
                    ),
                    child: Row(
                      children: [
                        AvatarChat(nama: a.nama, foto: a.foto, ukuran: 40),
                        const SizedBox(width: AppSpace.s14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.nama, style: AppText.title.copyWith(fontSize: 14)),
                              Text(a.kodeProfil, style: AppText.caption),
                            ],
                          ),
                        ),
                        if (a.peran == 'admin')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s8,
                              vertical: AppSpace.s4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text('ADMIN', style: AppText.label.copyWith(
                              fontSize: 10,
                              color: AppColors.onSurface,
                            )),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: SecondaryPillButton(
                label: 'Keluar dari grup',
                ikon: Icons.logout_rounded,
                teksWarna: AppColors.danger,
                onPressed: _keluar,
              ),
            ),
            const SizedBox(height: AppSpace.s24),
          ],
        ),
      ),
    );
  }
}
