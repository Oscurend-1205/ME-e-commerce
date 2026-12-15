import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_chat.dart';
import '../theme.dart';
import '../widgets/avatar_chat.dart';
import '../widgets/foto_dummy.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: galat ? TemaAplikasi.errorColor : TemaAplikasi.primary,
        behavior: SnackBarBehavior.floating,
      ),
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
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus teman?'),
        content: Text('${teman.nama} akan dihapus dari kontak Anda.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('BATAL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('HAPUS')),
        ],
      ),
    );
    if (yakin != true) return;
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
      builder: (context, _) => Scaffold(
        backgroundColor: TemaAplikasi.surfaceBright,
        appBar: AppBar(
          backgroundColor: TemaAplikasi.surfaceWhite,
          foregroundColor: TemaAplikasi.primary,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('Chat ME'),
          actions: [
            IconButton(
              tooltip: 'Tambah teman',
              icon: const Icon(Icons.person_add_alt_1_outlined),
              onPressed: _tambahTeman,
            ),
            IconButton(
              tooltip: 'Buat grup',
              icon: const Icon(Icons.group_add_outlined),
              onPressed: _buatGrup,
            ),
          ],
          bottom: TabBar(
            controller: _tab,
            labelColor: TemaAplikasi.primary,
            unselectedLabelColor: TemaAplikasi.mutedGray,
            indicatorColor: TemaAplikasi.primary,
            labelStyle: const TextStyle(fontSize: 13, letterSpacing: 0.8, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontSize: 13, letterSpacing: 0.8, fontWeight: FontWeight.w500),
            tabs: [
              _labelTab('CHAT', StateChat.belumDibacaNotifier.value),
              _labelTab('TEMAN', 0),
              _labelTab('NOTIFIKASI', StateChat.permintaanMasukNotifier.value),
            ],
          ),
        ),
        body: _memuat
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: TemaAplikasi.primary))
            : TabBarView(
                controller: _tab,
                children: [_tabChat(), _tabTeman(), _tabNotifikasi()],
              ),
      ),
    );
  }

  Widget _labelTab(String teks, int badge) => Tab(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(teks),
            if (badge > 0) ...[const SizedBox(width: 4), LencanaAngka(jumlah: badge)],
          ],
        ),
      );

  Widget _kosong(IconData ikon, String judul, String sub, {Widget? aksi}) {
    return RefreshIndicator(
      onRefresh: _segarkan,
      child: ListView(
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 48),
          Icon(ikon, size: 48, color: TemaAplikasi.mutedGray),
          const SizedBox(height: 12),
          Text(judul, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: TemaAplikasi.primary)),
          const SizedBox(height: 6),
          Text(sub, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary, height: 1.4)),
          if (aksi != null) ...[const SizedBox(height: 16), Center(child: aksi)],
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
        insetPadding: const EdgeInsets.all(16),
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
          aksi: OutlinedButton(onPressed: _segarkan, child: const Text('COBA LAGI')));
    }
    if (_percakapan.isEmpty) {
      return _kosong(
        Icons.chat_bubble_outline,
        'Belum ada obrolan',
        _teman.isEmpty
            ? 'Tambahkan teman lewat ID profil mereka, lalu mulai mengobrol.'
            : 'Pilih teman di tab TEMAN untuk mulai mengobrol, atau buat grup.',
        aksi: OutlinedButton.icon(
          onPressed: _teman.isEmpty ? _tambahTeman : () => _tab.animateTo(1),
          icon: Icon(_teman.isEmpty ? Icons.person_add_alt_1_outlined : Icons.people_outline, size: 18),
          label: Text(_teman.isEmpty ? 'TAMBAH TEMAN' : 'LIHAT TEMAN'),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _segarkan,
      child: ListView.separated(
        itemCount: _percakapan.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 76, color: TemaAplikasi.borderGray),
        itemBuilder: (context, i) {
          final p = _percakapan[i];
          final pratinjau = p.pesanTerakhir == null
              ? (p.grup ? '${p.jumlahAnggota} anggota' : 'Mulai obrolan')
              : '${p.pesanTerakhirMilikSaya ? 'Anda: ' : (p.grup && p.pengirimTerakhir != null ? '${p.pengirimTerakhir}: ' : '')}${p.pesanTerakhir}';
          return ListTile(
            tileColor: TemaAplikasi.surfaceWhite,
            onTap: () => _bukaRuang(p),
            leading: GestureDetector(
              onTap: p.grup ? null : () => _tampilkanFotoProfil(p.nama, p.foto),
              child: AvatarChat(nama: p.nama, foto: p.foto, grup: p.grup),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            title: Text(p.nama, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: p.belumDibaca > 0 ? FontWeight.w700 : FontWeight.w600,
                  color: TemaAplikasi.primary,
                )),
            subtitle: Text(pratinjau, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: p.belumDibaca > 0 ? TemaAplikasi.primary : TemaAplikasi.secondary,
                )),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatWaktuChat(p.diperbaruiPada),
                    style: const TextStyle(fontSize: 12, color: TemaAplikasi.mutedGray)),
                const SizedBox(height: 4),
                LencanaAngka(jumlah: p.belumDibaca),
              ],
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
      builder: (context, profil, _) => Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: TemaAplikasi.surfaceWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: TemaAplikasi.borderGray),
        ),
        child: Row(
          children: [
            const Icon(Icons.badge_outlined, size: 18, color: TemaAplikasi.secondary),
            const SizedBox(width: 10),
            Expanded(
              child: Row(
                children: [
                  const Text('ID Anda: ',
                      style: TextStyle(fontSize: 12, color: TemaAplikasi.secondary)),
                  Text(profil?.kodeProfil ?? '...',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: TemaAplikasi.primary)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Salin ID',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 17),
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
    return RefreshIndicator(
      onRefresh: _segarkan,
      child: ListView(
        children: [
          _kartuIdSaya(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Text('KONTAK (${_teman.length})',
                    style: const TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w700,
                        color: TemaAplikasi.primary)),
                const Spacer(),
                TextButton.icon(
                  onPressed: _tambahTeman,
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                  label: const Text('TAMBAH', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          if (_teman.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada teman. Ketuk TAMBAH lalu masukkan ID profil teman Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: TemaAplikasi.secondary),
              ),
            ),
          ..._teman.map((t) => ListTile(
                tileColor: TemaAplikasi.surfaceWhite,
                leading: GestureDetector(
                  onTap: () => _tampilkanFotoProfil(t.nama, t.foto),
                  child: AvatarChat(nama: t.nama, foto: t.foto, ukuran: 40),
                ),
                title: Text(t.nama, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: Text(t.kodeProfil, style: const TextStyle(fontSize: 11, color: TemaAplikasi.mutedGray)),
                onTap: () => _chatTeman(t),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) => v == 'chat' ? _chatTeman(t) : _hapusTeman(t),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'chat', child: Text('Kirim pesan')),
                    PopupMenuItem(value: 'hapus', child: Text('Hapus teman')),
                  ],
                ),
              )),
          const SizedBox(height: 24),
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
    return RefreshIndicator(
      onRefresh: _segarkan,
      child: ListView(
        children: [
          if (_masuk.isNotEmpty) _judulBagian('PERMINTAAN MASUK (${_masuk.length})'),
          ..._masuk.map((p) => Container(
                color: TemaAplikasi.surfaceWhite,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                margin: const EdgeInsets.only(bottom: 1),
                child: Row(
                  children: [
                    AvatarChat(nama: p.pelanggan.nama, foto: p.pelanggan.foto, ukuran: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.pelanggan.nama,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          Text('${p.pelanggan.kodeProfil} · ingin berteman',
                              style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tolak',
                      icon: const Icon(Icons.close_rounded, color: TemaAplikasi.errorColor),
                      onPressed: () => _prosesPermintaan(p, 'tolak'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: TemaAplikasi.primary),
                      onPressed: () => _prosesPermintaan(p, 'terima'),
                      child: const Text('TERIMA', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              )),
          if (_keluar.isNotEmpty) _judulBagian('MENUNGGU KONFIRMASI (${_keluar.length})'),
          ..._keluar.map((p) => ListTile(
                tileColor: TemaAplikasi.surfaceWhite,
                leading: AvatarChat(nama: p.pelanggan.nama, foto: p.pelanggan.foto, ukuran: 40),
                title: Text(p.pelanggan.nama, style: const TextStyle(fontSize: 14)),
                subtitle: Text(p.pelanggan.kodeProfil, style: const TextStyle(fontSize: 12)),
                trailing: TextButton(
                  onPressed: () => _prosesPermintaan(p, 'batal'),
                  child: const Text('BATALKAN', style: TextStyle(fontSize: 12)),
                ),
              )),
        ],
      ),
    );
  }

  Widget _judulBagian(String teks) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(teks,
            style: const TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w700,
                color: TemaAplikasi.primary)),
      );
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
