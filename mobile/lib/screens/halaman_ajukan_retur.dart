import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/pesanan.dart';
import '../services/layanan_api.dart';
import '../theme.dart';
import '../services/pengendali_tampilan.dart';

/// Form pengajuan retur & refund untuk pesanan yang sudah selesai.
/// Mengembalikan `true` lewat Navigator.pop bila pengajuan berhasil.
class HalamanAjukanRetur extends StatefulWidget {
  final Pesanan pesanan;

  const HalamanAjukanRetur({super.key, required this.pesanan});

  @override
  State<HalamanAjukanRetur> createState() => _HalamanAjukanReturState();
}

class _HalamanAjukanReturState extends State<HalamanAjukanRetur> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final _formKey = GlobalKey<FormState>();
  final _keteranganController = TextEditingController();
  final _bankController = TextEditingController();
  final _rekeningController = TextEditingController();
  final _pemilikController = TextEditingController();

  String? _alasan;
  bool _sedangMengirim = false;
  Map<String, String> _galatServer = const {};

  @override
  void dispose() {
    _tampilan.dispose();
    _keteranganController.dispose();
    _bankController.dispose();
    _rekeningController.dispose();
    _pemilikController.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    _tampilan.perbarui(() => _galatServer = const {});
    if (!_formKey.currentState!.validate()) return;

    _tampilan.perbarui(() => _sedangMengirim = true);
    final respon = await LayananApi.ajukanRetur(
      pesananId: widget.pesanan.id,
      alasan: _alasan!,
      keterangan: _keteranganController.text.trim(),
      namaBank: _bankController.text.trim(),
      nomorRekening: _rekeningController.text.trim(),
      namaPemilikRekening: _pemilikController.text.trim(),
    );
    if (!mounted) return;
    _tampilan.perbarui(() => _sedangMengirim = false);

    if (respon.berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(respon.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, true);
      return;
    }

    // Tampilkan galat validasi server di bawah field yang bersangkutan.
    final galat = <String, String>{};
    respon.errors?.forEach((kunci, nilai) {
      if (nilai is List && nilai.isNotEmpty) galat[kunci] = '${nilai.first}';
    });
    _tampilan.perbarui(() => _galatServer = galat);
    _formKey.currentState!.validate();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(respon.message),
        backgroundColor: TemaAplikasi.errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String? _wajib(String? nilai, String pesan) =>
      (nilai == null || nilai.trim().isEmpty) ? pesan : null;

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 18),
        child: Text(
          teks,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: TemaAplikasi.secondary,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
    final batas = widget.pesanan.batasRetur;

    return Scaffold(
      backgroundColor: TemaAplikasi.surfaceWhite,
      appBar: AppBar(
        backgroundColor: TemaAplikasi.surfaceWhite,
        foregroundColor: TemaAplikasi.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Ajukan Retur', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
            children: [
              Text(
                'Pesanan #${widget.pesanan.nomorPesanan}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Retur berlaku untuk seluruh isi pesanan. Setelah disetujui, kirim '
                'kembali barang ke toko; dana dikembalikan ke rekening di bawah '
                'setelah barang kami terima.'
                '${batas != null ? '\nBatas pengajuan: ${batas.substring(0, 10)}.' : ''}',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: TemaAplikasi.secondary,
                ),
              ),
              _label('ALASAN RETUR'),
              DropdownButtonFormField<String>(
                key: const Key('retur_alasan'),
                initialValue: _alasan,
                isExpanded: true,
                hint: const Text('Pilih alasan'),
                items: ReturPesanan.daftarAlasan.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => _tampilan.perbarui(() => _alasan = v),
                validator: (v) => v == null ? 'Pilih alasan retur.' : _galatServer['alasan'],
              ),
              _label('KETERANGAN'),
              TextFormField(
                key: const Key('retur_keterangan'),
                controller: _keteranganController,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  hintText: 'Jelaskan kendala barang yang diterima',
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 10) {
                    return 'Keterangan minimal 10 karakter.';
                  }
                  return _galatServer['keterangan'];
                },
              ),
              _label('REKENING PENGEMBALIAN DANA'),
              TextFormField(
                key: const Key('retur_bank'),
                controller: _bankController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'Nama bank / e-wallet, mis. BCA'),
                validator: (v) => _wajib(v, 'Nama bank wajib diisi.') ?? _galatServer['nama_bank'],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('retur_rekening'),
                controller: _rekeningController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(20),
                ],
                decoration: const InputDecoration(hintText: 'Nomor rekening'),
                validator: (v) {
                  final n = v?.trim() ?? '';
                  if (n.length < 6) return 'Nomor rekening harus 6–20 digit.';
                  return _galatServer['nomor_rekening'];
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('retur_pemilik'),
                controller: _pemilikController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Nama pemilik rekening'),
                validator: (v) =>
                    _wajib(v, 'Nama pemilik rekening wajib diisi.') ??
                    _galatServer['nama_pemilik_rekening'],
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  key: const Key('retur_kirim'),
                  onPressed: _sedangMengirim ? null : _kirim,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TemaAplikasi.primary,
                    foregroundColor: TemaAplikasi.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
                  ),
                  child: _sedangMengirim
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: TemaAplikasi.onPrimary,
                          ),
                        )
                      : const Text(
                          'KIRIM PENGAJUAN RETUR',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  },
    );
  }
}
