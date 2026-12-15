import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/chat.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_chat.dart';
import '../theme.dart';
import '../widgets/avatar_chat.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(respon.message),
        backgroundColor: respon.berhasil ? TemaAplikasi.primary : TemaAplikasi.errorColor,
        behavior: SnackBarBehavior.floating,
      ),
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
      builder: (context, _) => Scaffold(
        backgroundColor: TemaAplikasi.surfaceBright,
        appBar: AppBar(
          backgroundColor: TemaAplikasi.surfaceWhite,
          foregroundColor: TemaAplikasi.primary,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('TAMBAH TEMAN',
              style: TextStyle(fontSize: 14, letterSpacing: 1.8, fontWeight: FontWeight.w600)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ValueListenableBuilder<ProfilChat?>(
              valueListenable: StateChat.profilSayaNotifier,
              builder: (context, profil, _) => Container(
                padding: const EdgeInsets.all(16),
                color: TemaAplikasi.surfaceWhite,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('ID PROFIL ANDA',
                              style: TextStyle(fontSize: 12, letterSpacing: 1.4, color: TemaAplikasi.secondary)),
                          Text(profil?.kodeProfil ?? '...',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: profil == null
                          ? null
                          : () {
                              Clipboard.setData(ClipboardData(text: profil.kodeProfil));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('ID profil disalin: ${profil.kodeProfil}')),
                              );
                            },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('SALIN'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text('CARI LEWAT ID PROFIL',
                style: TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(
              controller: _kode,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _cari(),
              decoration: InputDecoration(
                hintText: 'Contoh: ME7K2Q9X',
                filled: true,
                fillColor: TemaAplikasi.surfaceWhite,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: _mencari
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.search),
                  onPressed: _mencari ? null : _cari,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_galat != null)
              Text(_galat!, style: const TextStyle(fontSize: 12, color: TemaAplikasi.errorColor)),
            if (_hasil != null)
              Container(
                padding: const EdgeInsets.all(16),
                color: TemaAplikasi.surfaceWhite,
                child: Row(
                  children: [
                    AvatarChat(nama: _hasil!.nama, foto: _hasil!.foto, ukuran: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_hasil!.nama, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          Text(_hasil!.kodeProfil,
                              style: const TextStyle(fontSize: 12, color: TemaAplikasi.secondary)),
                        ],
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: TemaAplikasi.primary),
                      onPressed: (_tombol.aktif && !_mengirim) ? _aksi : null,
                      child: Text(_mengirim ? '...' : _tombol.label, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
