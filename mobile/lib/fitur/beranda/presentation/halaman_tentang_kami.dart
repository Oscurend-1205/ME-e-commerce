import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';

/// Halaman "Tentang Kami" yang merender konten Markdown (.md) dari panel admin.
class HalamanTentangKami extends StatelessWidget {
  final String markdown;

  const HalamanTentangKami({super.key, required this.markdown});

  @override
  Widget build(BuildContext context) {
    final blok = _uraiBlok(markdown);
    return AppScaffold(
      header: HeaderNavigasi(
        judul: 'Tentang Kami',
        onKembali: () => Navigator.maybePop(context),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.layar,
          AppSpace.s12,
          AppSpace.layar,
          AppSpace.s32,
        ),
        itemCount: blok.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s10),
        itemBuilder: (context, i) => blok[i],
      ),
    );
  }

  List<Widget> _uraiBlok(String sumber) {
    final hasil = <Widget>[];
    final baris = sumber.replaceAll('\r\n', '\n').split('\n');
    final paragraf = <String>[];

    void flushParagraf() {
      if (paragraf.isEmpty) return;
      hasil.add(_teksRich(paragraf.join(' '), AppText.body));
      paragraf.clear();
    }

    for (final mentah in baris) {
      final t = mentah.trim();
      if (t.isEmpty) {
        flushParagraf();
        continue;
      }
      if (t == '---' || t == '***') {
        flushParagraf();
        hasil.add(
          const Divider(height: AppSpace.s16, color: AppColors.divider),
        );
        continue;
      }
      if (t.startsWith('### ')) {
        flushParagraf();
        hasil.add(
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: _teksRich(t.substring(4), AppText.title),
          ),
        );
        continue;
      }
      if (t.startsWith('## ')) {
        flushParagraf();
        hasil.add(
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s12),
            child: _teksRich(t.substring(3), AppText.h2),
          ),
        );
        continue;
      }
      if (t.startsWith('# ')) {
        flushParagraf();
        hasil.add(_teksRich(t.substring(2), AppText.h1));
        continue;
      }
      if (t.startsWith('- ') || t.startsWith('* ')) {
        flushParagraf();
        hasil.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2, right: AppSpace.s8),
                child: Text('•', style: AppText.body),
              ),
              Expanded(child: _teksRich(t.substring(2), AppText.body)),
            ],
          ),
        );
        continue;
      }
      paragraf.add(t);
    }
    flushParagraf();
    return hasil;
  }

  Widget _teksRich(String teks, TextStyle dasar) {
    final spans = <InlineSpan>[];
    final pola = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*|`(.+?)`');
    var indeks = 0;

    for (final m in pola.allMatches(teks)) {
      if (m.start > indeks) {
        spans.add(TextSpan(text: teks.substring(indeks, m.start)));
      }
      if (m.group(1) != null) {
        spans.add(
          TextSpan(
            text: m.group(1),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (m.group(2) != null) {
        spans.add(
          TextSpan(
            text: m.group(2),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else if (m.group(3) != null) {
        spans.add(
          TextSpan(
            text: m.group(3),
            style: const TextStyle(
              fontFamily: 'monospace',
              backgroundColor: AppColors.surfaceMuted,
            ),
          ),
        );
      }
      indeks = m.end;
    }
    if (indeks < teks.length) {
      spans.add(TextSpan(text: teks.substring(indeks)));
    }
    return Text.rich(
      TextSpan(
        style: dasar.copyWith(height: 1.55, color: AppColors.onSurface),
        children: spans,
      ),
    );
  }
}
