import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import '../../../core/hasil.dart';
import '../data/auth_repository_impl.dart';
import '../domain/auth_repository.dart';
import '../domain/sesi_pengguna.dart';
import '../domain/usecases/lengkapi_profil.dart';
import 'lengkapi_profil_controller.dart';
import 'auth_wiring.dart';

/// Halaman pelengkapan profil setelah mendaftar/masuk pertama kali dengan Google.
/// Menampilkan Nama Lengkap (editable), Email (tidak dapat diubah), dan No. Telepon.
class HalamanLengkapiProfilGoogle extends StatefulWidget {
  final int pelangganId;
  final String token;
  final String namaAwal;
  final String email;
  final String? noTelpAwal;
  final String? foto;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final AuthRepository repositori;

  const HalamanLengkapiProfilGoogle({
    super.key,
    required this.pelangganId,
    required this.token,
    required this.namaAwal,
    required this.email,
    this.noTelpAwal,
    this.foto,
    this.repositori = const AuthRepositoryImpl(),
  });

  @override
  State<HalamanLengkapiProfilGoogle> createState() =>
      _HalamanLengkapiProfilGoogleState();
}

class _HalamanLengkapiProfilGoogleState
    extends State<HalamanLengkapiProfilGoogle> {
  late final LengkapiProfilController _c = LengkapiProfilController(
    lengkapi: LengkapiProfil(widget.repositori),
    sesi: SesiPengguna(
      pelangganId: widget.pelangganId,
      token: widget.token,
      nama: widget.namaAwal,
      email: widget.email,
      noTelp: widget.noTelpAwal,
      foto: widget.foto,
    ),
    simpanSesi: simpanSesiKeStatePengguna,
  );
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _emailController;
  late final TextEditingController _noTelpController;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.namaAwal);
    _emailController = TextEditingController(text: widget.email);
    _noTelpController = TextEditingController(text: widget.noTelpAwal ?? '');
  }

  @override
  void dispose() {
    _c.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _noTelpController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final hasil = await _c.simpan(
      nama: _namaController.text,
      noTelp: _noTelpController.text,
    );
    if (!mounted) return;

    switch (hasil) {
      case Sukses():
        Navigator.pop(context, true);
      case Gagal(:final pesan):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesan),
            backgroundColor: TemaAplikasi.errorColor,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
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
                        onPressed: _c.sedangMemproses ? null : _simpan,
                        child: _c.sedangMemproses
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
