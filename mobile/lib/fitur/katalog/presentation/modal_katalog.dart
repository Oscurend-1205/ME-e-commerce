import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import '../domain/aturan_katalog.dart';
import 'katalog_controller.dart';

/// Bottom sheet "Urutkan produk".
void tampilkanModalSort(BuildContext context, KatalogController c) {
    showModalBottomSheet(
      context: context,
      backgroundColor: TemaAplikasi.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (context) {
        final opsi = AturanKatalog.opsiUrutan;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'URUTKAN PRODUK',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.0,
                          color: TemaAplikasi.primary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                ...opsi.map((item) {
                  final terpilih = c.urutan == item;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(
                      item,
                      style: TextStyle(
                        fontSize: 13,
                        letterSpacing: 1.0,
                        fontWeight: terpilih
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: terpilih
                            ? TemaAplikasi.primary
                            : TemaAplikasi.secondary,
                      ),
                    ),
                    trailing: terpilih
                        ? const Icon(
                            Icons.check,
                            size: 18,
                            color: TemaAplikasi.primary,
                          )
                        : null,
                    onTap: () {
                      c.setUrutan(item);
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
}

/// Bottom sheet "Filter kurasi".
void tampilkanModalFilter(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: TemaAplikasi.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'FILTER KURASI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.0,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(height: 24),
                const Text(
                  'STATUS PRODUK',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: TemaAplikasi.secondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterTagKatalog('Eksklusif Atelier', true),
                    FilterTagKatalog('Baru Tiba', false),
                    FilterTagKatalog('Wol Murni', false),
                    FilterTagKatalog('Sutra Murni', false),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'PALET WARNA',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: TemaAplikasi.secondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterTagKatalog('Obsidian (Noir)', true),
                    FilterTagKatalog('Blanc Ivoire', false),
                    FilterTagKatalog('Charcoal Gris', false),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Filter kurasi diterapkan.'),
                          duration: Duration(milliseconds: 1500),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TemaAplikasi.primary,
                      foregroundColor: TemaAplikasi.onPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'TERAPKAN FILTER (3)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
}

class FilterTagKatalog extends StatelessWidget {
  final String label;
  final bool aktif;
  const FilterTagKatalog(this.label, this.aktif, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: aktif ? TemaAplikasi.primary : TemaAplikasi.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: aktif ? TemaAplikasi.onPrimary : TemaAplikasi.secondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}