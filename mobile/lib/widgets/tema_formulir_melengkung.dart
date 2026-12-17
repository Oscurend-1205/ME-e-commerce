import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Membuat kolom isian dan tombol di dalam [child] bersudut melengkung
/// (dipakai halaman masuk & daftar) tanpa mengubah tema global aplikasi.
class TemaFormulirMelengkung extends StatelessWidget {
  final Widget child;
  const TemaFormulirMelengkung({super.key, required this.child});

  static const double _radius = 16;

  @override
  Widget build(BuildContext context) {
    final dasar = Theme.of(context);
    OutlineInputBorder garis(Color warna, [double lebar = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: warna, width: lebar),
        );
    final bentuk = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_radius),
    );

    return Theme(
      data: dasar.copyWith(
        inputDecorationTheme: dasar.inputDecorationTheme.copyWith(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
          border: garis(TemaAplikasi.borderGray),
          enabledBorder: garis(TemaAplikasi.borderGray),
          focusedBorder: garis(TemaAplikasi.primary, 1.5),
          errorBorder: garis(TemaAplikasi.errorColor),
          focusedErrorBorder: garis(TemaAplikasi.errorColor, 1.5),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: (dasar.elevatedButtonTheme.style ?? const ButtonStyle())
              .copyWith(shape: WidgetStatePropertyAll(bentuk)),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: (dasar.outlinedButtonTheme.style ?? const ButtonStyle())
              .copyWith(shape: WidgetStatePropertyAll(bentuk)),
        ),
      ),
      child: child,
    );
  }
}
