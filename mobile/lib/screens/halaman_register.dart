import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_pengguna.dart';
import '../theme.dart';
import 'halaman_lengkapi_profil_google.dart';
import 'halaman_login.dart';

class HalamanRegister extends StatefulWidget {
  const HalamanRegister({super.key});

  @override
  State<HalamanRegister> createState() => _HalamanRegisterState();
}

class _HalamanRegisterState extends State<HalamanRegister> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noTelpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _konfirmasiPasswordController = TextEditingController();

  bool _sedangMemproses = false;
  bool _lihatPassword = false;
  static bool _googleSudahInit = false;

  Future<void> _daftarDenganGoogle() async {
    _tampilan.perbarui(() => _sedangMemproses = true);
    try {
      if (!_googleSudahInit) {
        const serverClientId = String.fromEnvironment(
          'GOOGLE_CLIENT_ID',
          defaultValue:
              '446997829322-tskvcaraau06lmikcfd2phjo0getddjo.apps.googleusercontent.com',
        );
        await GoogleSignIn.instance.initialize(
          serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
        );
        _googleSudahInit = true;
      }

      final akun = await GoogleSignIn.instance.authenticate();
      final idToken = akun.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        if (!mounted) return;
        _tampilan.perbarui(() => _sedangMemproses = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Token Google tidak tersedia.'),
            backgroundColor: TemaAplikasi.errorColor,
          ),
        );
        return;
      }

      final respon = await LayananApi.loginGoogle(idToken: idToken);
      if (!mounted) return;
      _tampilan.perbarui(() => _sedangMemproses = false);

      if (respon.berhasil && respon.data != null) {
        final data = respon.data as Map<String, dynamic>;
        final pelanggan = data['pelanggan'] is Map
            ? Map<String, dynamic>.from(data['pelanggan'] as Map)
            : data;
        final token = data['token'] as String;
        final pelangganBaru = data['pelanggan_baru'] == true;

        StatePengguna.setLoggedIn(
          pelangganId: pelanggan['id'] as int,
          token: token,
          nama: pelanggan['nama']?.toString() ?? 'Pelanggan',
          email: pelanggan['email']?.toString() ?? '',
          noTelp: pelanggan['no_telp']?.toString(),
          foto: pelanggan['foto']?.toString(),
        );
        StatePengguna.sinkronkanKeranjang();

        if (!mounted) return;
        if (pelangganBaru) {
          await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => HalamanLengkapiProfilGoogle(
                pelangganId: pelanggan['id'] as int,
                token: token,
                namaAwal: pelanggan['nama']?.toString() ?? '',
                email: pelanggan['email']?.toString() ?? '',
                noTelpAwal: pelanggan['no_telp']?.toString(),
                foto: pelanggan['foto']?.toString(),
              ),
            ),
          );
          if (!mounted) return;
        }
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              respon.message.isNotEmpty
                  ? respon.message
                  : 'Daftar dengan Google gagal.',
            ),
            backgroundColor: TemaAplikasi.errorColor,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _tampilan.perbarui(() => _sedangMemproses = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Daftar dengan Google dibatalkan atau gagal: $e'),
          backgroundColor: TemaAplikasi.errorColor,
        ),
      );
    }
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _noTelpController.dispose();
    _passwordController.dispose();
    _konfirmasiPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    if (!_formKey.currentState!.validate()) return;

    _tampilan.perbarui(() => _sedangMemproses = true);

    final respon = await LayananApi.register(
      nama: _namaController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      noTelp: _noTelpController.text.trim(),
    );

    if (!mounted) return;

    _tampilan.perbarui(() => _sedangMemproses = false);

    if (respon.berhasil && respon.data != null) {
      final data = respon.data as Map<String, dynamic>;
      StatePengguna.setLoggedIn(
        pelangganId: data['id'] as int,
        token: data['token'] as String,
        nama: data['nama'] as String,
        email: data['email'] as String,
        noTelp: data['no_telp'] as String?,
        foto: data['foto'] as String?,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(respon.message),
          backgroundColor: TemaAplikasi.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(respon.message),
          backgroundColor: TemaAplikasi.errorColor,
          behavior: SnackBarBehavior.floating,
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
                  style: TextStyle(fontFamily: TemaAplikasi.fontLogo, 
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
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                        .hasMatch(value.trim())) {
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
                  obscureText: !_lihatPassword,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Minimal 6 karakter',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _lihatPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: TemaAplikasi.secondary,
                      ),
                      onPressed: () {
                        _tampilan.perbarui(() => _lihatPassword = !_lihatPassword);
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
                  obscureText: !_lihatPassword,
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
                    onPressed: _sedangMemproses ? null : _submitRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TemaAplikasi.primary,
                      foregroundColor: TemaAplikasi.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    child: _sedangMemproses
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
                    onPressed: _sedangMemproses ? null : _daftarDenganGoogle,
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
    );
  },
    );
  }
}
