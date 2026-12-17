import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../models/produk.dart';
import '../../../theme.dart';
import '../data/produk_admin_repository_impl.dart';
import '../domain/aturan_produk_admin.dart';
import '../domain/produk_admin_repository.dart';
import '../domain/usecases/simpan_produk.dart';
import 'form_produk_controller.dart';

/// Form tambah/ubah produk beserta daftar varian (ukuran, warna, stok).
/// Dipakai oleh HalamanKelolaProduk; mengembalikan `true` bila tersimpan.
class HalamanFormProduk extends StatefulWidget {
  final Produk? produk;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final ProdukAdminRepository repositori;

  const HalamanFormProduk({
    super.key,
    this.produk,
    this.repositori = const ProdukAdminRepositoryImpl(),
  });

  @override
  State<HalamanFormProduk> createState() => _HalamanFormProdukState();
}

class _HalamanFormProdukState extends State<HalamanFormProduk> {
  late final FormProdukController _c = FormProdukController(
    produk: widget.produk,
    simpan: SimpanProduk(widget.repositori),
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final galatVarian = _c.galatVarian();
    if (galatVarian != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(galatVarian),
          backgroundColor: TemaAplikasi.errorColor,
        ),
      );
      return;
    }

    final hasil = await _c.simpan();
    if (!mounted) return;

    switch (hasil) {
      case Sukses():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _c.modeUbah
                  ? 'Produk berhasil diubah.'
                  : 'Produk berhasil ditambahkan.',
            ),
            backgroundColor: TemaAplikasi.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context, true);
      case Gagal(:final pesan, :final errors):
        _tampilkanGalat(pesan, errors);
    }
  }

  void _tampilkanGalat(String pesan, Map<String, dynamic>? errors) {
    final daftarPesan = AturanProdukAdmin.pesanGalat(pesan, errors);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TemaAplikasi.surfaceWhite,
        title: const Text(
          'Gagal Menyimpan',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: TemaAplikasi.primary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: daftarPesan
              .map(
                (t) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '• $t',
                    style: const TextStyle(
                      fontSize: 12,
                      color: TemaAplikasi.secondary,
                      height: 1.4,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('MENGERTI'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: TemaAplikasi.surfaceBright,
          appBar: AppBar(
            backgroundColor: TemaAplikasi.surfaceWhite,
            foregroundColor: TemaAplikasi.primary,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(
              _c.modeUbah ? 'UBAH PRODUK' : 'TAMBAH PRODUK',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.0,
              ),
            ),
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _field(
                  _c.nama,
                  'Nama Produk *',
                  validator: AturanProdukAdmin.wajib,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _c.harga,
                        'Harga (Rp) *',
                        keyboardType: TextInputType.number,
                        validator: AturanProdukAdmin.angkaPositif,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _c.kategori,
                        'Kategori *',
                        hint: 'Atasan / Bawahan / Aksesori',
                        validator: AturanProdukAdmin.wajib,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _c.bahan,
                        'Bahan *',
                        validator: AturanProdukAdmin.wajib,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _c.merek,
                        'Merek *',
                        validator: AturanProdukAdmin.wajib,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _field(_c.deskripsi, 'Deskripsi', maxLines: 3),
                const SizedBox(height: 12),
                _field(
                  _c.gambar,
                  'Nama File Gambar (opsional)',
                  hint: 'contoh: 37.jpg',
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Produk Tersedia',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                  subtitle: const Text(
                    'Produk nonaktif tidak dapat dipesan pembeli.',
                    style: TextStyle(
                      fontSize: 12,
                      color: TemaAplikasi.mutedGray,
                    ),
                  ),
                  value: _c.tersedia,
                  activeThumbColor: TemaAplikasi.primary,
                  onChanged: _c.ubahTersedia,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'VARIAN (UKURAN × WARNA × STOK)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _c.tambahBarisVarian,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('TAMBAH VARIAN'),
                    ),
                  ],
                ),
                ..._c.daftarVarian.asMap().entries.map((entry) {
                  final index = entry.key;
                  final v = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TemaAplikasi.surfaceWhite,
                      border: Border.all(color: TemaAplikasi.borderGray),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _fieldKecil(
                                v.ukuran,
                                'Ukuran',
                                hint: 'S / 32 / All Size',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _fieldKecil(
                                v.warna,
                                'Warna',
                                hint: 'Hitam',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _fieldKecil(
                                v.stok,
                                'Stok',
                                keyboardType: TextInputType.number,
                                validator: AturanProdukAdmin.stokValid,
                              ),
                            ),
                            IconButton(
                              onPressed: _c.daftarVarian.length > 1
                                  ? () => _c.hapusBarisVarian(index)
                                  : null,
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                size: 20,
                                color: TemaAplikasi.errorColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _c.sedangMenyimpan ? null : _simpan,
                    child: _c.sedangMenyimpan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: TemaAplikasi.onPrimary,
                            ),
                          )
                        : Text(
                            _c.modeUbah ? 'SIMPAN PERUBAHAN' : 'TAMBAH PRODUK',
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Widget _fieldKecil(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
      ),
    );
  }
}
