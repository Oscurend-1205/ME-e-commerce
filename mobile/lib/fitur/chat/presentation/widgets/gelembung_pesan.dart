import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../models/chat.dart';
import '../../../rincian_produk/presentation/halaman_rincian_produk.dart';
import '../../../../theme.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_dimens.dart';
import '../../../../theme/app_shadows.dart';
import '../../../../theme/app_text_styles.dart';
import '../../../../widgets/format_rupiah.dart';
import '../../../../widgets/foto_dummy.dart';
import '../../domain/aturan_chat.dart';

/// Penanda tanggal ("Hari ini", "Kemarin", "12 Mar 2026") di antara pesan.
class PenandaTanggal extends StatelessWidget {
  final DateTime? waktu;
  const PenandaTanggal({super.key, required this.waktu});

  static const _bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String get _teks {
    final w = waktu;
    if (w == null) return '';
    final n = DateTime.now();
    final hariIni = DateTime(n.year, n.month, n.day);
    final selisih = hariIni.difference(DateTime(w.year, w.month, w.day)).inDays;
    if (selisih == 0) return 'Hari ini';
    if (selisih == 1) return 'Kemarin';
    return '${w.day} ${_bulan[w.month - 1]} ${w.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (waktu == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s12,
          vertical: AppSpace.s4,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.78),
          borderRadius: AppRadius.pillAll,
        ),
        child: Text(_teks, style: AppText.caption.copyWith(fontSize: 11)),
      ),
    );
  }
}

class GelembungPesan extends StatelessWidget {
  final PesanChat pesan;
  final bool tampilNama;
  final void Function(String url) onKlikGambar;

  /// 0 = mengirim, 1 = terkirim, 2 = sampai, 3 = dibaca.
  final int statusKirim;
  final int? sayaId;
  final VoidCallback onLongPress;
  final VoidCallback onBalas;

  const GelembungPesan({
    super.key,
    required this.pesan,
    required this.tampilNama,
    required this.onKlikGambar,
    required this.statusKirim,
    required this.onLongPress,
    required this.onBalas,
    this.sayaId,
  });

  static final RegExp _regexUrl = RegExp(
    r'(https?://[^\s]+)',
    caseSensitive: false,
  );

  @override
  Widget build(BuildContext context) {
    if (pesan.sistem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s14,
              vertical: AppSpace.s6,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.85),
              borderRadius: AppRadius.cardAll,
            ),
            child: Text(
              pesan.isi,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                fontSize: 12,
                height: 1.35,
                color: AppColors.onSurfaceMuted,
              ),
            ),
          ),
        ),
      );
    }

    final milik = pesan.milikSaya;
    final warnaTeks = milik ? AppColors.onPrimary : AppColors.onSurface;
    final warnaWaktu = milik
        ? AppColors.onPrimary.withValues(alpha: 0.7)
        : AppColors.onSurfaceMuted;

    return Align(
      alignment: milik ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        child: IntrinsicWidth(
          child: GestureDetector(
            onLongPress: onLongPress,
            // Geser ke kanan untuk membalas.
            onHorizontalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 400) onBalas();
            },
            child: Container(
              margin: EdgeInsets.only(top: tampilNama ? 10 : 3, bottom: 3),
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s12,
                AppSpace.s8,
                AppSpace.s12,
                AppSpace.s6,
              ),
              decoration: BoxDecoration(
                color: milik ? AppColors.primary : AppColors.surface,
                border: milik ? null : Border.all(color: AppColors.divider),
                boxShadow: milik ? null : AppShadows.soft,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(AppRadius.card),
                  topRight: const Radius.circular(AppRadius.card),
                  bottomLeft: Radius.circular(
                    milik ? AppRadius.card : AppSpace.s6,
                  ),
                  bottomRight: Radius.circular(
                    milik ? AppSpace.s6 : AppRadius.card,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tampilNama)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s4),
                      child: Text(
                        pesan.pengirim?.nama ?? 'Pengguna ME',
                        style: AppText.caption.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ),
                  if (pesan.balasan != null && !pesan.dihapus)
                    KutipanBalasan(balasan: pesan.balasan!, milikBubble: milik),
                  _bangunIsiPesan(context, warnaTeks),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Text(
                        formatWaktuChat(pesan.dibuatPada),
                        style: TextStyle(fontSize: 10.5, color: warnaWaktu),
                      ),
                      if (milik && !pesan.dihapus) ...[
                        const SizedBox(width: 4),
                        Icon(
                          switch (statusKirim) {
                            0 => Icons.schedule,
                            1 => Icons.done_rounded,
                            _ => Icons.done_all_rounded,
                          },
                          size: 13.5,
                          // Biru = sudah dibaca.
                          color: statusKirim == 3
                              ? const Color(0xFF38BDF8)
                              : warnaWaktu,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bangunIsiPesan(BuildContext context, Color warnaTeks) {
    if (pesan.dihapus) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.block_rounded,
            size: 15,
            color: warnaTeks.withValues(alpha: 0.6),
          ),
          const SizedBox(width: 6),
          Text(
            'Pesan ini telah dihapus',
            style: TextStyle(
              fontSize: 13.5,
              fontStyle: FontStyle.italic,
              color: warnaTeks.withValues(alpha: 0.7),
            ),
          ),
        ],
      );
    }

    if (pesan.jenis == 'gambar' && pesan.lampiranUrl != null) {
      return GestureDetector(
        onTap: () => onKlikGambar(pesan.lampiranUrl!),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 210,
            height: 210,
            child: FotoDummy.bangunGambar(
              url: pesan.lampiranUrl!,
              fit: BoxFit.cover,
            ),
          ),
        ),
      );
    }

    if (pesan.jenis == 'dokumen') {
      final ukuranKb = pesan.ukuranLampiran != null
          ? '${(pesan.ukuranLampiran! / 1024).ceil()} KB'
          : 'Dokumen';
      return InkWell(
        onTap: pesan.lampiranUrl == null
            ? null
            : () => launchUrl(
                Uri.parse(pesan.lampiranUrl!),
                mode: LaunchMode.externalApplication,
              ),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s10),
          decoration: BoxDecoration(
            color: pesan.milikSaya
                ? AppColors.primary.withValues(alpha: 0.15)
                : AppColors.surfaceMuted,
            borderRadius: AppRadius.thumbAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.insert_drive_file_rounded, color: warnaTeks, size: 26),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pesan.namaLampiran ?? pesan.isi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: warnaTeks,
                      ),
                    ),
                    Text(
                      ukuranKb,
                      style: TextStyle(
                        fontSize: 11,
                        color: warnaTeks.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (pesan.jenis == 'produk' && pesan.produk != null) {
      final prod = pesan.produk!;
      return InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HalamanRincianProduk(produkId: prod.id),
            ),
          );
        },
        child: Container(
          width: 220,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.thumbAll,
            border: Border.all(color: AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (prod.gambarUrl != null)
                SizedBox(
                  height: 125,
                  width: double.infinity,
                  child: FotoDummy.bangunGambar(
                    url: prod.gambarUrl!,
                    fit: BoxFit.cover,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (prod.kategori.isNotEmpty)
                      Text(
                        prod.kategori.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    Text(
                      prod.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatRupiah(prod.harga),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Teks biasa: link otomatis + sebutan (@nama) yang di-tag.
    final namaTag =
        pesan.tag.map((t) => t.nama).where((n) => n.isNotEmpty).toList()
          ..sort((x, y) => y.length.compareTo(x.length));
    final regex = namaTag.isEmpty
        ? _regexUrl
        : RegExp(
            '(https?://[^\\s]+)|(@(?:${namaTag.map(RegExp.escape).join('|')}))',
            caseSensitive: false,
          );

    final spans = <InlineSpan>[];
    int indeksTerakhir = 0;
    for (final match in regex.allMatches(pesan.isi)) {
      if (match.start > indeksTerakhir) {
        spans.add(
          TextSpan(text: pesan.isi.substring(indeksTerakhir, match.start)),
        );
      }
      final teksCocok = match.group(0)!;
      final adalahLink = teksCocok.toLowerCase().startsWith('http');
      if (adalahLink) {
        spans.add(
          TextSpan(
            text: teksCocok,
            style: TextStyle(
              color: pesan.milikSaya
                  ? const Color(0xFFFDE68A)
                  : const Color(0xFF0284C7),
              decoration: TextDecoration.underline,
              fontWeight: FontWeight.w500,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                launchUrl(
                  Uri.parse(teksCocok),
                  mode: LaunchMode.externalApplication,
                );
              },
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: teksCocok,
            style: TextStyle(
              color: pesan.milikSaya
                  ? const Color(0xFF7DD3FC)
                  : const Color(0xFF0369A1),
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }
      indeksTerakhir = match.end;
    }
    if (indeksTerakhir < pesan.isi.length) {
      spans.add(TextSpan(text: pesan.isi.substring(indeksTerakhir)));
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: 14.5, height: 1.38, color: warnaTeks),
        children: spans,
      ),
    );
  }
}

/// Kutipan pesan yang dibalas di dalam gelembung.
class KutipanBalasan extends StatelessWidget {
  final BalasanChat balasan;
  final bool milikBubble;
  const KutipanBalasan({
    super.key,
    required this.balasan,
    required this.milikBubble,
  });

  @override
  Widget build(BuildContext context) {
    final aksen = milikBubble ? const Color(0xFFFDE68A) : AppColors.primary;
    final teks = milikBubble ? AppColors.onPrimary : AppColors.onSurface;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
      decoration: BoxDecoration(
        color: milikBubble
            ? Colors.white.withValues(alpha: 0.14)
            : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(color: aksen, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            balasan.milikSaya
                ? 'Anda'
                : (balasan.pengirimNama ?? 'Pengguna ME'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: aksen,
            ),
          ),
          Text(
            balasan.ringkas,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              fontStyle: balasan.dihapus ? FontStyle.italic : null,
              color: teks.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
