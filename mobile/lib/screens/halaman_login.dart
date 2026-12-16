import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../services/layanan_api.dart';
import '../services/state_pengguna.dart';
import '../theme.dart';
import 'halaman_lengkapi_profil_google.dart';
import 'halaman_lupa_password.dart';
import 'halaman_register.dart';
import '../services/pengendali_tampilan.dart';

class HalamanLogin extends StatefulWidget {
  const HalamanLogin({super.key});

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

class _HalamanLoginState extends State<HalamanLogin> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _sedangMemproses = false;
  bool _lihatPassword = false;
  static bool _googleSudahInit = false;

  Future<void> _prosesLoginGoogle() async {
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
            content: Text(
              'Token Google tidak tersedia. Pastikan Google OAuth sudah dikonfigurasi.',
            ),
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
                  : 'Login Google gagal.',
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
          content: Text('Login Google dibatalkan atau gagal: $e'),
          backgroundColor: TemaAplikasi.errorColor,
        ),
      );
    }
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_formKey.currentState!.validate()) return;

    _tampilan.perbarui(() => _sedangMemproses = true);

    final respon = await LayananApi.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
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
      // Sinkronkan keranjang setelah login
      StatePengguna.sinkronkanKeranjang();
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

  Future<void> _bukaLupaPassword() async {
    final email = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanLupaPassword(
          emailAwal: _emailController.text.trim(),
        ),
      ),
    );
    // Setelah reset berhasil, isi email otomatis dan kosongkan password lama.
    if (email != null && mounted) {
      _emailController.text = email;
      _passwordController.clear();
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
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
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
                  'Masuk ke Akun Anda',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: TemaAplikasi.primary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Silakan masuk untuk melanjutkan berbelanja di ME Atelier.',
                  style: TextStyle(
                    fontSize: 13,
                    color: TemaAplikasi.secondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 36),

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
                const SizedBox(height: 22),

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
                    hintText: 'Masukkan password',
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
                    return null;
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('tombol_lupa_password'),
                    onPressed: _sedangMemproses ? null : _bukaLupaPassword,
                    child: const Text(
                      'Lupa password?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Tombol Login
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _sedangMemproses ? null : _submitLogin,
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
                            'MASUK',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),

                // Tombol Login Google
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _sedangMemproses ? null : _prosesLoginGoogle,
                    icon: const LogoGoogle(size: 18),
                    label: const Text(
                      'MASUK DENGAN GOOGLE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Link ke Register
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Belum punya akun? ',
                        style: TextStyle(
                          fontSize: 13,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HalamanRegister(),
                            ),
                          );
                        },
                        child: const Text(
                          'Daftar di sini',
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

class LogoGoogle extends StatelessWidget {
  final double size;

  const LogoGoogle({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LogoGooglePainter()),
    );
  }
}

class _LogoGooglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    final radius = s * 0.42;
    final stroke = s * 0.18;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Merah (atas)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.95, false, paint);

    // Kuning (kiri)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.45, 1.28, false, paint);

    // Hijau (bawah)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.73, false, paint);

    // Biru (kanan) + garis horizontal huruf G
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.08, 0.80, false, paint);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius, center.dy),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
