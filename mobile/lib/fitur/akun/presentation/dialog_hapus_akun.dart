import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import '../domain/usecases/hapus_akun.dart';
import 'hapus_akun_controller.dart';

/// Dialog konfirmasi hapus akun: wajib mengetik password. Menutup dengan
/// `true` bila akun terhapus; tetap terbuka bila server menolak.
Future<bool?> tampilkanDialogHapusAkun(
  BuildContext context, {
  required HapusAkun hapus,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => DialogHapusAkun(hapus: hapus),
  );
}

/// Pemilik [HapusAkunController] + controller teks password.
class DialogHapusAkun extends StatefulWidget {
  final HapusAkun hapus;

  const DialogHapusAkun({super.key, required this.hapus});

  @override
  State<DialogHapusAkun> createState() => _DialogHapusAkunState();
}

class _DialogHapusAkunState extends State<DialogHapusAkun> {
  final TextEditingController _password = TextEditingController();
  late final HapusAkunController _c = HapusAkunController(widget.hapus);

  @override
  void dispose() {
    _password.dispose();
    _c.dispose();
    super.dispose();
  }

  Future<void> _hapus() async {
    final berhasil = await _c.hapus(_password.text);
    if (berhasil && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (ctx, _) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Akun?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nama, email, nomor telepon, dan isi keranjang Anda akan dihapus permanen dan tidak dapat dikembalikan. '
              'Riwayat pesanan tetap disimpan toko sebagai bukti transaksi.',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: TemaAplikasi.secondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('input_password_hapus_akun'),
              controller: _password,
              obscureText: true,
              enabled: !_c.sedangMemproses,
              decoration: InputDecoration(
                labelText: 'Ketik password Anda',
                errorText: _c.pesanGalat,
                errorMaxLines: 4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _c.sedangMemproses
                ? null
                : () => Navigator.pop(ctx, false),
            child: const Text(
              'BATAL',
              style: TextStyle(color: TemaAplikasi.secondary),
            ),
          ),
          TextButton(
            onPressed: _c.sedangMemproses ? null : _hapus,
            child: _c.sedangMemproses
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'HAPUS AKUN',
                    style: TextStyle(
                      color: TemaAplikasi.errorColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
