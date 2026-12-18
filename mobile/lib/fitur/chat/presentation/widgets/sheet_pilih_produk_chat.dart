import 'package:material_ui/material_ui.dart';

import '../../../../models/produk.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_dimens.dart';
import '../../../../theme/app_text_styles.dart';
import '../../../../widgets/format_rupiah.dart';
import '../../../../widgets/foto_dummy.dart';
import '../../domain/aturan_chat.dart';

class SheetPilihProdukChat extends StatefulWidget {
  final List<Produk> daftar;
  const SheetPilihProdukChat({super.key, required this.daftar});

  @override
  State<SheetPilihProdukChat> createState() => _SheetPilihProdukChatState();
}

class _SheetPilihProdukChatState extends State<SheetPilihProdukChat> {
  final ValueNotifier<String> _kataKunci = ValueNotifier<String>('');

  @override
  void dispose() {
    _kataKunci.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: _kataKunci,
    builder: (context, kataKunci, _) => _bangun(context, kataKunci),
  );

  Widget _bangun(BuildContext context, String kataKunci) {
    final tersaring = AturanChat.saringProduk(widget.daftar, kataKunci);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
                const SizedBox(height: AppSpace.s12),
                Text(
                  'Bagikan Produk Katalog ME',
                  style: AppText.h2.copyWith(fontSize: 17),
                ),
                const SizedBox(height: AppSpace.s10),
                TextField(
                  onChanged: (v) => _kataKunci.value = v,
                  style: AppText.body.copyWith(color: AppColors.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Cari baju atau aksesori…',
                    hintStyle: AppText.caption,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.onSurfaceMuted,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceMuted,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                      vertical: AppSpace.s12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.cardAll,
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: scrollCtrl,
              itemCount: tersaring.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.divider),
              itemBuilder: (_, i) {
                final p = tersaring[i];
                return ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: FotoDummy.bangunGambar(
                        url: p.fotoUrl,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  title: Text(
                    p.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(fontSize: 14),
                  ),
                  subtitle: Text(
                    formatRupiah(p.harga),
                    style: AppText.title.copyWith(
                      fontSize: 13,
                      color: AppColors.onSurface,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.send_rounded,
                    size: 18,
                    color: AppColors.onSurface,
                  ),
                  onTap: () => Navigator.pop(ctx, p),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
