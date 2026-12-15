import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_chat.dart';
import '../theme.dart';
import '../widgets/avatar_chat.dart';
import 'halaman_chat.dart' show formatWaktuChat;
import 'halaman_pilih_teman.dart';

/// Ruang obrolan pribadi / grup. Pesan baru diambil dengan polling tiap 3 detik.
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
  bool _habis = false;
  bool _mengirim = false;
  Timer? _timer;

  int get _idTerakhir => _pesan.where((p) => !p.sedangDikirim).fold(0, (m, p) => p.id > m ? p.id : m);

  @override
  void initState() {
    super.initState();
    StateChat.percakapanAktifId = _percakapan.id;
    _muatAwal();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _muatBaru());
    _gulir.addListener(() {
      // ListView terbalik: ujung atas riwayat = maxScrollExtent
      if (_gulir.position.pixels >= _gulir.position.maxScrollExtent - 80) _muatLama();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (StateChat.percakapanAktifId == _percakapan.id) StateChat.percakapanAktifId = null;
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
    if (_memuat) return;
    final respon = await LayananApi.ambilPesanChat(_percakapan.id, setelahId: _idTerakhir);
    if (!mounted || !respon.berhasil) return;
    final baru = _baca(respon.data).where((b) => !_pesan.any((p) => p.id == b.id)).toList();
    if (baru.isEmpty) return;
    _tampilan.perbarui(() => _pesan.addAll(baru));
    if (_percakapan.grup && baru.any((p) => p.sistem)) _muatDetail();
  }

  Future<void> _muatLama() async {
    if (_memuatLama || _habis || _pesan.isEmpty) return;
    _memuatLama = true;
    final respon = await LayananApi.ambilPesanChat(_percakapan.id, sebelumId: _pesan.first.id);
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
      _percakapan = PercakapanChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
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
        final terkirim = PesanChat.fromJson(Map<String, dynamic>.from(respon.data as Map));
        if (!_pesan.any((p) => p.id == terkirim.id)) _pesan.add(terkirim);
      }
    });
    if (!respon.berhasil) {
      _input.text = isi;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(respon.message), backgroundColor: TemaAplikasi.errorColor),
      );
    }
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
          backgroundColor: _latar,
          appBar: AppBar(
            backgroundColor: TemaAplikasi.surfaceWhite,
            foregroundColor: TemaAplikasi.primary,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: 0,
            shape: const Border(bottom: BorderSide(color: TemaAplikasi.borderGray)),
            title: InkWell(
              onTap: _percakapan.grup ? _bukaInfo : null,
              child: Row(
                children: [
                  AvatarChat(nama: _percakapan.nama, foto: _percakapan.foto, grup: _percakapan.grup, ukuran: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_percakapan.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.25)),
                        const SizedBox(height: 1),
                        Text(
                          _percakapan.grup
                              ? '${_percakapan.jumlahAnggota} anggota · ketuk untuk info'
                              : (_percakapan.lawan?.kodeProfil ?? ''),
                          style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (_percakapan.grup)
                IconButton(icon: const Icon(Icons.info_outline), onPressed: _bukaInfo),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: TemaAplikasi.primary))
                    : _pesan.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.chat_bubble_outline_rounded, size: 40, color: TemaAplikasi.mutedGray),
                                SizedBox(height: 12),
                                Text('Belum ada pesan',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                                SizedBox(height: 4),
                                Text('Kirim pesan pertama untuk memulai obrolan.',
                                    style: TextStyle(fontSize: 13, color: TemaAplikasi.secondary)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: _gulir,
                            reverse: true,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            itemCount: urutan.length,
                            itemBuilder: (context, i) {
                              final p = urutan[i];
                              // Nama pengirim di grup hanya pada pesan pertama dari rangkaian
                              final berikutnya = i + 1 < urutan.length ? urutan[i + 1] : null;
                              final tampilNama = _percakapan.grup &&
                                  !p.milikSaya &&
                                  !p.sistem &&
                                  (berikutnya == null || berikutnya.pengirim?.id != p.pengirim?.id || berikutnya.sistem);
                              final gelembung = _GelembungPesan(pesan: p, tampilNama: tampilNama);
                              // Penanda tanggal di atas pesan pertama setiap hari
                              if (berikutnya == null || !_hariSama(berikutnya.dibuatPada, p.dibuatPada)) {
                                return Column(
                                  children: [_PenandaTanggal(waktu: p.dibuatPada), gelembung],
                                );
                              }
                              return gelembung;
                            },
                          ),
              ),
              _bangunInput(),
            ],
          ),
        );
      },
    );
  }

  static const Color _latar = Color(0xFFF2F2F2);

  static bool _hariSama(DateTime? a, DateTime? b) =>
      a != null && b != null && a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _bangunInput() {
    return Container(
      decoration: const BoxDecoration(
        color: TemaAplikasi.surfaceWhite,
        border: Border(top: BorderSide(color: TemaAplikasi.borderGray)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 2000,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Tulis pesan...',
                    hintStyle: const TextStyle(fontSize: 15, color: TemaAplikasi.mutedGray),
                    counterText: '',
                    filled: true,
                    fillColor: TemaAplikasi.surfaceContainerLow,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: TemaAplikasi.primary, width: 1),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 46,
                height: 46,
                child: IconButton.filled(
                  tooltip: 'Kirim',
                  style: IconButton.styleFrom(backgroundColor: TemaAplikasi.primary),
                  icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 22),
                  onPressed: _kirim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Penanda tanggal ("Hari ini", "Kemarin", "12 Mar 2026") di antara pesan.
class _PenandaTanggal extends StatelessWidget {
  final DateTime? waktu;
  const _PenandaTanggal({required this.waktu});

  static const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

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
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(_teks,
          style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3, color: TemaAplikasi.mutedGray)),
    );
  }
}

class _GelembungPesan extends StatelessWidget {
  final PesanChat pesan;
  final bool tampilNama;
  const _GelembungPesan({required this.pesan, required this.tampilNama});

  @override
  Widget build(BuildContext context) {
    if (pesan.sistem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: TemaAplikasi.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(pesan.isi,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, height: 1.35, color: TemaAplikasi.secondary)),
          ),
        ),
      );
    }

    final milik = pesan.milikSaya;
    final warnaTeks = milik ? Colors.white : TemaAplikasi.primary;
    final warnaWaktu = milik ? const Color(0xB3FFFFFF) : TemaAplikasi.mutedGray;
    return Align(
      alignment: milik ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        child: Container(
          margin: EdgeInsets.only(top: tampilNama ? 12 : 2, bottom: 2),
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
          decoration: BoxDecoration(
            color: milik ? TemaAplikasi.primary : TemaAplikasi.surfaceWhite,
            border: milik ? null : Border.all(color: TemaAplikasi.borderGray),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(milik ? 16 : 4),
              bottomRight: Radius.circular(milik ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (tampilNama)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(pesan.pengirim?.nama ?? 'Pengguna ME',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: TemaAplikasi.secondary)),
                ),
              Text(pesan.isi, style: TextStyle(fontSize: 15, height: 1.4, color: warnaTeks)),
              const SizedBox(height: 3),
              Align(
                alignment: Alignment.bottomRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(formatWaktuChat(pesan.dibuatPada),
                        style: TextStyle(fontSize: 11, color: warnaWaktu)),
                    if (milik) ...[
                      const SizedBox(width: 4),
                      Icon(pesan.sedangDikirim ? Icons.schedule : Icons.done_rounded,
                          size: 14, color: warnaWaktu),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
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
    _tampilan.perbarui(() => _grup = PercakapanChat.fromJson(Map<String, dynamic>.from(respon.data as Map)));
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
      builder: (context, _) => Scaffold(
        backgroundColor: TemaAplikasi.surfaceBright,
        appBar: AppBar(
          backgroundColor: TemaAplikasi.surfaceWhite,
          foregroundColor: TemaAplikasi.primary,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('Info Grup'),
        ),
        body: ListView(
          children: [
            Container(
              color: TemaAplikasi.surfaceWhite,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  AvatarChat(nama: _grup.nama, grup: true, ukuran: 72),
                  const SizedBox(height: 12),
                  Text(_grup.nama, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${_grup.anggota.length} anggota',
                      style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Text('ANGGOTA',
                      style: TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  if (_grup.sayaAdmin)
                    TextButton.icon(
                      onPressed: _tambahAnggota,
                      icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                      label: const Text('TAMBAH', style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ),
            ..._grup.anggota.map((a) => ListTile(
                  tileColor: TemaAplikasi.surfaceWhite,
                  leading: AvatarChat(nama: a.nama, foto: a.foto, ukuran: 40),
                  title: Text(a.nama),
                  subtitle: Text(a.kodeProfil, style: const TextStyle(fontSize: 12)),
                  trailing: a.peran == 'admin'
                      ? const Text('ADMIN',
                          style: TextStyle(fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w700))
                      : null,
                )),
            const SizedBox(height: 24),
            ListTile(
              tileColor: TemaAplikasi.surfaceWhite,
              leading: const Icon(Icons.logout_rounded, color: TemaAplikasi.errorColor),
              title: const Text('Keluar dari grup', style: TextStyle(color: TemaAplikasi.errorColor)),
              onTap: _keluar,
            ),
          ],
        ),
      ),
    );
  }
}
