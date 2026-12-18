import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/hasil.dart';
import '../../../models/pesanan.dart';
import '../../../theme.dart';
import '../data/retur_repository_impl.dart';
import '../domain/aturan_retur.dart';
import '../domain/retur_repository.dart';
import '../domain/usecases/ajukan_retur.dart';
import 'retur_controller.dart';

/// Form pengajuan retur & refund untuk pesanan yang sudah selesai.
/// Mengembalikan `true` lewat Navigator.pop bila pengajuan berhasil.
class HalamanAjukanRetur extends StatefulWidget {
  final Pesanan pesanan;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final ReturRepository repositori;

  const HalamanAjukanRetur({
    super.key,
    required this.pesanan,
    this.repositori = const ReturRepositoryImpl(),
  });

  @override
  State<HalamanAjukanRetur> createState() => _HalamanAjukanReturState();
}

class _HalamanAjukanReturState extends State<HalamanAjukanRetur> {
  late final ReturController _c = ReturController(
    pesananId: widget.pesanan.id,
    ajukan: AjukanRetur(widget.repositori),
  );
  final _formKey = GlobalKey<FormState>();
  final _keteranganController = TextEditingController();
  final _bankController = TextEditingController();
  final _rekeningController = TextEditingController();
  final _pemilikController = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    _keteranganController.dispose();
    _bankController.dispose();
    _rekeningController.dispose();
    _pemilikController.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    _c.bersihkanGalat();
    if (!_formKey.currentState!.validate()) return;

    final hasil = await _c.kirim(
      keterangan: _keteranganController.text,
      namaBank: _bankController.text,
      nomorRekening: _rekeningController.text,
      namaPemilikRekening: _pemilikController.text,
    );
    if (!mounted) return;

    switch (hasil) {
      case Sukses(:final data):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data), behavior: SnackBarBehavior.floating),
        );
        Navigator.pop(context, true);
      case Gagal(:final pesan):
        // Galat validasi server tampil di bawah field yang bersangkutan.
        _formKey.currentState!.validate();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesan),
            backgroundColor: TemaAplikasi.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Widget _label(String teks) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 18),
    child: Text(
      teks,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: TemaAplikasi.secondary,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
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
                    initialValue: _c.alasan,
                    isExpanded: true,
                    hint: const Text('Pilih alasan'),
                    items: ReturPesanan.daftarAlasan.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        )
                        .toList(),
                    onChanged: _c.pilihAlasan,
                    validator: (v) => v == null
                        ? 'Pilih alasan retur.'
                        : _c.galatServer['alasan'],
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
                    validator: (v) =>
                        AturanRetur.validasiKeterangan(v) ??
                        _c.galatServer['keterangan'],
                  ),
                  _label('REKENING PENGEMBALIAN DANA'),
                  TextFormField(
                    key: const Key('retur_bank'),
                    controller: _bankController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Nama bank / e-wallet, mis. BCA',
                    ),
                    validator: (v) =>
                        AturanRetur.wajib(v, 'Nama bank wajib diisi.') ??
                        _c.galatServer['nama_bank'],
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
                    decoration: const InputDecoration(
                      hintText: 'Nomor rekening',
                    ),
                    validator: (v) =>
                        AturanRetur.validasiRekening(v) ??
                        _c.galatServer['nomor_rekening'],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('retur_pemilik'),
                    controller: _pemilikController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Nama pemilik rekening',
                    ),
                    validator: (v) =>
                        AturanRetur.wajib(
                          v,
                          'Nama pemilik rekening wajib diisi.',
                        ) ??
                        _c.galatServer['nama_pemilik_rekening'],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      key: const Key('retur_kirim'),
                      onPressed: _c.sedangMengirim ? null : _kirim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TemaAplikasi.primary,
                        foregroundColor: TemaAplikasi.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      child: _c.sedangMengirim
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
