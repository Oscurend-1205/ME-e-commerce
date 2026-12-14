import 'package:material_ui/material_ui.dart';

import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_pengguna.dart';
import '../theme.dart';

/// Halaman pelengkapan profil setelah mendaftar/masuk pertama kali dengan Google.
/// Menampilkan Nama Lengkap (editable), Email (tidak dapat diubah), dan No. Telepon.
class HalamanLengkapiProfilGoogle extends StatefulWidget {
  final int pelangganId;
  final String token;
  final String namaAwal;
  final String email;
  final String? noTelpAwal;
  final String? foto;

  const HalamanLengkapiProfilGoogle({
    super.key,
    required this.pelangganId,
    required this.token,
    required this.namaAwal,
    required this.email,
    this.noTelpAwal,
    this.foto,
  });

  @override
  State<HalamanLengkapiProfilGoogle> createState() =>
      _HalamanLengkapiProfilGoogleState();
}

class _HalamanLengkapiProfilGoogleState
    extends State<HalamanLengkapiProfilGoogle> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _emailController;
  late final TextEditingController _noTelpController;
  bool _sedangMemproses = false;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.namaAwal);
    _emailController = TextEditingController(text: widget.email);
    _noTelpController = TextEditingController(text: widget.noTelpAwal ?? '');
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _noTelpController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    _tampilan.perbarui(() => _sedangMemproses = true);

    final respon = await LayananApi.perbaruiProfil(
      nama: _namaController.text.trim(),
      noTelp: _noTelpController.text.trim(),
    );

    if (!mounted) return;
    _tampilan.perbarui(() => _sedangMemproses = false);

    if (respon.berhasil) {
      StatePengguna.setLoggedIn(
        pelangganId: widget.pelangganId,
        token: widget.token,
        nama: _namaController.text.trim(),
        email: widget.email,
        noTelp: _noTelpController.text.trim(),
        foto: widget.foto,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            respon.message.isNotEmpty
                ? respon.message
                : 'Gagal menyimpan profil.',
          ),
          backgroundColor: TemaAplikasi.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: TemaAplikasi.surfaceBright,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: TemaAplikasi.surfaceWhite,
            foregroundColor: TemaAplikasi.primary,
            elevation: 0,
            title: const Text(
              'LENGKAPI PROFIL',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Satu Langkah Lagi',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Lengkapi nama lengkap dan nomor telepon Anda untuk melanjutkan.',
                      style: TextStyle(
                        fontSize: 13,
                        color: TemaAplikasi.secondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _namaController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'NAMA LENGKAP',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama lengkap wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      readOnly: true,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'EMAIL (TIDAK DAPAT DIUBAH)',
                        border: OutlineInputBorder(),
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _noTelpController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'NOMOR TELEPON',
                        hintText: 'Contoh: 081234567890',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nomor telepon wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _sedangMemproses ? null : _simpan,
                        child: _sedangMemproses
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: TemaAplikasi.onPrimary,
                                ),
                              )
                            : const Text('SIMPAN & LANJUTKAN'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
