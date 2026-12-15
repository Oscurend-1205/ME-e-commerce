import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../theme.dart';
import '../widgets/avatar_chat.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(galat)));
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(respon.message), backgroundColor: TemaAplikasi.errorColor),
      );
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
          title: Text(_modeTambah ? 'TAMBAH ANGGOTA' : 'GRUP BARU',
              style: const TextStyle(fontSize: 14, letterSpacing: 1.8, fontWeight: FontWeight.w600)),
        ),
        body: Column(
          children: [
            if (!_modeTambah)
              Container(
                color: TemaAplikasi.surfaceWhite,
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _nama,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Nama grup',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Text('PILIH DARI KONTAK (${_dipilih.length} dipilih)',
                      style: const TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Expanded(
              child: _pilihan.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Semua teman Anda sudah menjadi anggota grup ini.',
                            textAlign: TextAlign.center),
                      ),
                    )
                  : ListView(
                      children: _pilihan
                          .map((t) => CheckboxListTile(
                                tileColor: TemaAplikasi.surfaceWhite,
                                activeColor: TemaAplikasi.primary,
                                value: _dipilih.contains(t.id),
                                onChanged: (v) => _tampilan.perbarui(() {
                                  v == true ? _dipilih.add(t.id) : _dipilih.remove(t.id);
                                }),
                                secondary: AvatarChat(nama: t.nama, foto: t.foto, ukuran: 40),
                                title: Text(t.nama),
                                subtitle: Text(t.kodeProfil, style: const TextStyle(fontSize: 11)),
                              ))
                          .toList(),
                    ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: TemaAplikasi.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _menyimpan ? null : _simpan,
              child: Text(_menyimpan
                  ? 'MENYIMPAN...'
                  : _modeTambah
                      ? 'TAMBAHKAN KE GRUP'
                      : 'BUAT GRUP'),
            ),
          ),
        ),
      ),
    );
  }
}
