import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/layanan_api.dart';
import '../theme.dart';
import '../services/pengendali_tampilan.dart';

/// Lupa password dua langkah:
/// 1. Masukkan email → server mengirim kode 6 digit.
/// 2. Masukkan kode + password baru → password diganti, semua sesi lama dicabut.
class HalamanLupaPassword extends StatefulWidget {
  final String? emailAwal;

  const HalamanLupaPassword({super.key, this.emailAwal});

  @override
  State<HalamanLupaPassword> createState() => _HalamanLupaPasswordState();
}

class _HalamanLupaPasswordState extends State<HalamanLupaPassword> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final _formEmailKey = GlobalKey<FormState>();
  final _formResetKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _kodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _konfirmasiController = TextEditingController();

  bool _kodeTerkirim = false;
  bool _sedangMemproses = false;
  bool _lihatPassword = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.emailAwal ?? '');
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _emailController.dispose();
    _kodeController.dispose();
    _passwordController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  void _tampilkanPesan(String pesan, {bool galat = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: galat ? TemaAplikasi.errorColor : TemaAplikasi.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _kirimKode() async {
    if (!_formEmailKey.currentState!.validate()) return;

    _tampilan.perbarui(() => _sedangMemproses = true);
    final respon = await LayananApi.lupaPassword(_emailController.text.trim());
    if (!mounted) return;
    _tampilan.perbarui(() => _sedangMemproses = false);

    if (respon.berhasil) {
      _tampilan.perbarui(() => _kodeTerkirim = true);
      _tampilkanPesan(respon.message);
    } else {
      _tampilkanPesan(respon.message, galat: true);
    }
  }

  Future<void> _resetPassword() async {
    if (!_formResetKey.currentState!.validate()) return;

    _tampilan.perbarui(() => _sedangMemproses = true);
    final respon = await LayananApi.resetPassword(
      email: _emailController.text.trim(),
      kode: _kodeController.text.trim(),
      password: _passwordController.text,
      konfirmasiPassword: _konfirmasiController.text,
    );
    if (!mounted) return;
    _tampilan.perbarui(() => _sedangMemproses = false);

    if (respon.berhasil) {
      _tampilkanPesan(respon.message);
      Navigator.pop(context, _emailController.text.trim());
    } else {
      _tampilkanPesan(respon.message, galat: true);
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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lupa Password',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  color: TemaAplikasi.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _kodeTerkirim
                    ? 'Masukkan kode 6 digit yang kami kirim ke ${_emailController.text.trim()}, lalu buat password baru.'
                    : 'Masukkan email akun Anda. Kami akan mengirim kode untuk mengatur ulang password.',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: TemaAplikasi.secondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              _kodeTerkirim ? _bangunFormReset() : _bangunFormEmail(),
            ],
          ),
        ),
      ),
    );
  },
    );
  }

  Widget _bangunFormEmail() {
    return Form(
      key: _formEmailKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('EMAIL'),
          TextFormField(
            key: const Key('input_email_lupa'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(fontSize: 14),
            decoration: const InputDecoration(hintText: 'nama@domain.com'),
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
          const SizedBox(height: 32),
          _tombolUtama('KIRIM KODE', _kirimKode),
        ],
      ),
    );
  }

  Widget _bangunFormReset() {
    return Form(
      key: _formResetKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('KODE RESET'),
          TextFormField(
            key: const Key('input_kode_reset'),
            controller: _kodeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 18, letterSpacing: 6),
            decoration: const InputDecoration(hintText: '000000', counterText: ''),
            validator: (value) {
              if (value == null || value.trim().length != 6) {
                return 'Kode reset terdiri dari 6 angka.';
              }
              return null;
            },
          ),
          const SizedBox(height: 22),
          _label('PASSWORD BARU'),
          TextFormField(
            controller: _passwordController,
            obscureText: !_lihatPassword,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Minimal 8 karakter',
              suffixIcon: IconButton(
                icon: Icon(
                  _lihatPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: TemaAplikasi.secondary,
                ),
                onPressed: () => _tampilan.perbarui(() => _lihatPassword = !_lihatPassword),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Password baru wajib diisi.';
              }
              if (value.length < 8) {
                return 'Password baru minimal 8 karakter.';
              }
              return null;
            },
          ),
          const SizedBox(height: 22),
          _label('KONFIRMASI PASSWORD BARU'),
          TextFormField(
            controller: _konfirmasiController,
            obscureText: !_lihatPassword,
            style: const TextStyle(fontSize: 14),
            decoration: const InputDecoration(hintText: 'Ulangi password baru'),
            validator: (value) {
              if (value != _passwordController.text) {
                return 'Konfirmasi password tidak cocok.';
              }
              return null;
            },
          ),
          const SizedBox(height: 32),
          _tombolUtama('SIMPAN PASSWORD BARU', _resetPassword),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _sedangMemproses ? null : _kirimKode,
              child: const Text(
                'Kirim ulang kode',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: _sedangMemproses
                  ? null
                  : () => _tampilan.perbarui(() {
                        _kodeTerkirim = false;
                        _kodeController.clear();
                      }),
              child: const Text(
                'Ganti email',
                style: TextStyle(fontSize: 12.5, color: TemaAplikasi.secondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 10,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w700,
          color: TemaAplikasi.secondary,
        ),
      ),
    );
  }

  Widget _tombolUtama(String teks, VoidCallback aksi) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _sedangMemproses ? null : aksi,
        style: ElevatedButton.styleFrom(
          backgroundColor: TemaAplikasi.primary,
          foregroundColor: TemaAplikasi.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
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
            : Text(
                teks,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
      ),
    );
  }
}
