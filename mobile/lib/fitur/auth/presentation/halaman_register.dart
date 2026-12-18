import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import 'halaman_login.dart';
import '../../../widgets/tema_formulir_melengkung.dart';
import '../../../core/hasil.dart';
import '../data/auth_repository_impl.dart';
import '../domain/auth_repository.dart';
import 'auth_controller.dart';
import 'auth_wiring.dart';

class HalamanRegister extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai API & plugin sungguhan.
  final AuthRepository repositori;
  final PenyediaTokenGoogle penyediaGoogle;

  const HalamanRegister({
    super.key,
    this.repositori = const AuthRepositoryImpl(),
    this.penyediaGoogle = const PenyediaTokenGoogleImpl(),
  });

  @override
  State<HalamanRegister> createState() => _HalamanRegisterState();
}

class _HalamanRegisterState extends State<HalamanRegister> {
  late final AuthController _c = buatAuthController(
    widget.repositori,
    widget.penyediaGoogle,
  );
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noTelpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _konfirmasiPasswordController = TextEditingController();

  Future<void> _daftarDenganGoogle() async {
    final hasil = await _c.denganGoogle(label: 'Daftar dengan Google');
    if (!mounted) return;
    await selesaikanMasukGoogle(context, hasil);
  }

  @override
  void dispose() {
    _c.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _noTelpController.dispose();
    _passwordController.dispose();
    _konfirmasiPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    if (!_formKey.currentState!.validate()) return;

    final hasil = await _c.daftar(
      nama: _namaController.text,
      email: _emailController.text,
      password: _passwordController.text,
      noTelp: _noTelpController.text,
    );
    if (!mounted) return;

    switch (hasil) {
      case Sukses(:final data):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data.pesan),
            backgroundColor: TemaAplikasi.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context, true);
      case Gagal(:final pesan):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesan),
            backgroundColor: TemaAplikasi.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return TemaFormulirMelengkung(
          child: Scaffold(
            backgroundColor: TemaAplikasi.surfaceWhite,
            appBar: AppBar(
              backgroundColor: TemaAplikasi.surfaceWhite,
              foregroundColor: TemaAplikasi.primary,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.close_rounded, size: 22),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 40),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ME',
                        style: TextStyle(
                          fontFamily: TemaAplikasi.fontLogo,
                          fontSize: 42,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 6,
                          color: TemaAplikasi.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Buat Akun Baru',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          color: TemaAplikasi.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Daftarkan diri Anda untuk mulai berbelanja di ME Atelier.',
                        style: TextStyle(
                          fontSize: 13,
                          color: TemaAplikasi.secondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Nama
                      const Text(
                        'NAMA LENGKAP',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _namaController,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          hintText: 'Nama lengkap Anda',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Email
                      const Text(
                        'EMAIL',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          hintText: 'nama@domain.com',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Email wajib diisi.';
                          }
                          if (!RegExp(
                            r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                          ).hasMatch(value.trim())) {
                            return 'Format email tidak valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // No. Telepon (opsional)
                      const Text(
                        'NO. TELEPON (OPSIONAL)',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _noTelpController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          hintText: '08xxxxxxxxxx',
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Password
                      const Text(
                        'PASSWORD',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: !_c.lihatPassword,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Minimal 6 karakter',
                          suffixIcon: IconButton(
                            icon: Icon(
                              _c.lihatPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                              color: TemaAplikasi.secondary,
                            ),
                            onPressed: () {
                              _c.alihkanLihatPassword();
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi.';
                          }
                          if (value.length < 6) {
                            return 'Password minimal 6 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Konfirmasi Password
                      const Text(
                        'KONFIRMASI PASSWORD',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _konfirmasiPasswordController,
                        obscureText: !_c.lihatPassword,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          hintText: 'Ulangi password',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Konfirmasi password wajib diisi.';
                          }
                          if (value != _passwordController.text) {
                            return 'Password tidak cocok.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 30),

                      // Tombol Daftar
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _c.sedangMemproses
                              ? null
                              : _submitRegister,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: TemaAplikasi.primary,
                            foregroundColor: TemaAplikasi.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _c.sedangMemproses
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: TemaAplikasi.onPrimary,
                                  ),
                                )
                              : const Text(
                                  'DAFTAR',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Tombol Daftar dengan Google
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: _c.sedangMemproses
                              ? null
                              : _daftarDenganGoogle,
                          icon: const LogoGoogle(size: 18),
                          label: const Text(
                            'DAFTAR DENGAN GOOGLE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Link ke Login
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Sudah punya akun? ',
                              style: TextStyle(
                                fontSize: 13,
                                color: TemaAplikasi.secondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: const Text(
                                'Masuk di sini',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: TemaAplikasi.primary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
