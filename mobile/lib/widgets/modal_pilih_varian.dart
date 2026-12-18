import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/keranjang.dart';
import '../models/produk.dart';
import '../motion/motion.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_pengguna.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text_styles.dart';
import 'circle_icon_button.dart';
import 'format_rupiah.dart';
import 'foto_dummy.dart';
import 'pill_buttons.dart';
import 'quantity_stepper.dart';

enum ModeModalVarian { tambah, ubah }

/// Bottom sheet pemilihan Ukuran, Warna, dan Jumlah (design_mobile.md §7):
/// radius 28, handle 40×4, latar `surface` + bayangan `lift`.
/// Dipakai untuk Tambah ke Keranjang dan Edit item di Keranjang.
class ModalPilihVarian extends StatefulWidget {
  final Produk? produk;
  final int? produkId;
  final ModeModalVarian mode;
  final Varian? varianAwal;
  final String? ukuranAwal;
  final String? warnaAwal;
  final int jumlahAwal;
  final Future<bool> Function(Varian varian, int jumlah) onKonfirmasi;

  const ModalPilihVarian({
    super.key,
    this.produk,
    this.produkId,
    this.mode = ModeModalVarian.tambah,
    this.varianAwal,
    this.ukuranAwal,
    this.warnaAwal,
    this.jumlahAwal = 1,
    required this.onKonfirmasi,
  }) : assert(
         produk != null || produkId != null,
         'Produk atau produkId harus disediakan',
       );

  /// Helper statis untuk menampilkan modal Tambah ke Keranjang
  static Future<bool?> tampilkanTambah(
    BuildContext context, {
    required Produk produk,
    Varian? varianAwal,
    int jumlahAwal = 1,
    required Future<bool> Function(Varian varian, int jumlah) onKonfirmasi,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ModalPilihVarian(
        produk: produk,
        mode: ModeModalVarian.tambah,
        varianAwal: varianAwal,
        jumlahAwal: jumlahAwal,
        onKonfirmasi: onKonfirmasi,
      ),
    );
  }

  /// Helper statis untuk menampilkan modal Ubah Varian & Jumlah di Keranjang
  static Future<bool?> tampilkanUbah(
    BuildContext context, {
    required ItemKeranjang item,
    required Future<bool> Function(Varian varian, int jumlah) onKonfirmasi,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ModalPilihVarian(
        produkId: item.produkId,
        mode: ModeModalVarian.ubah,
        ukuranAwal: item.ukuran,
        warnaAwal: item.warna,
        jumlahAwal: item.jumlah,
        onKonfirmasi: onKonfirmasi,
      ),
    );
  }

  @override
  State<ModalPilihVarian> createState() => _ModalPilihVarianState();
}

class _ModalPilihVarianState extends State<ModalPilihVarian> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  Produk? _produk;
  bool _memuatProduk = false;
  String? _pesanGalatProduk;

  List<Varian> _daftarVarian = [];
  String? _ukuranTerpilih;
  String? _warnaTerpilih;
  int _jumlah = 1;

  bool _sedangMemproses = false;
  String? _pesanGalatAksi;

  @override
  void initState() {
    super.initState();
    _jumlah = widget.jumlahAwal > 0 ? widget.jumlahAwal : 1;
    _ukuranTerpilih = widget.ukuranAwal ?? widget.varianAwal?.ukuran;
    _warnaTerpilih = widget.warnaAwal ?? widget.varianAwal?.warna;

    if (widget.produk != null) {
      _produk = widget.produk;
      if (_produk!.varian != null && _produk!.varian!.isNotEmpty) {
        _daftarVarian = _produk!.varian!;
        _inisialisasiPilihanAwal();
      } else {
        _ambilRincianProduk(_produk!.id);
      }
    } else if (widget.produkId != null) {
      _ambilRincianProduk(widget.produkId!);
    }
  }

  Future<void> _ambilRincianProduk(int produkId) async {
    _tampilan.perbarui(() {
      _memuatProduk = true;
      _pesanGalatProduk = null;
    });

    final respon = await LayananApi.ambilRincianProduk(produkId);

    if (!mounted) return;

    if (respon.berhasil && respon.data != null) {
      final p = Produk.fromJson(respon.data as Map<String, dynamic>);
      _tampilan.perbarui(() {
        _produk = p;
        _daftarVarian = p.varian ?? [];
        _memuatProduk = false;
        _inisialisasiPilihanAwal();
      });
    } else {
      _tampilan.perbarui(() {
        _memuatProduk = false;
        _pesanGalatProduk = respon.message.isNotEmpty
            ? respon.message
            : 'Gagal memuat varian produk.';
      });
    }
  }

  void _inisialisasiPilihanAwal() {
    if (_daftarVarian.isEmpty) return;

    // Jika sudah ada ukuran dan warna awal, pastikan valid
    if (_ukuranTerpilih != null && _warnaTerpilih != null) {
      final ada = _daftarVarian.any(
        (v) => v.ukuran == _ukuranTerpilih && v.warna == _warnaTerpilih,
      );
      if (ada) return;
    }

    // Jika belum dipilih, coba pilih varian pertama yang stok > 0
    final varianTersedia = _daftarVarian.firstWhere(
      (v) => v.stok > 0,
      orElse: () => _daftarVarian.first,
    );

    _tampilan.perbarui(() {
      _ukuranTerpilih = varianTersedia.ukuran;
      _warnaTerpilih = varianTersedia.warna;
    });
  }

  List<String> get _daftarUkuran {
    final setUkuran = <String>{};
    for (final v in _daftarVarian) {
      setUkuran.add(v.ukuran);
    }
    return setUkuran.toList();
  }

  List<String> get _daftarWarna {
    final setWarna = <String>{};
    final sumber = _ukuranTerpilih != null
        ? _daftarVarian.where((v) => v.ukuran == _ukuranTerpilih)
        : _daftarVarian;
    for (final v in sumber) {
      setWarna.add(v.warna);
    }
    return setWarna.toList();
  }

  bool _ukuranHabis(String ukuran) {
    return _daftarVarian
        .where((v) => v.ukuran == ukuran)
        .every((v) => v.stok == 0);
  }

  bool _warnaHabis(String warna) {
    final sumber = _ukuranTerpilih != null
        ? _daftarVarian.where(
            (v) => v.ukuran == _ukuranTerpilih && v.warna == warna,
          )
        : _daftarVarian.where((v) => v.warna == warna);
    if (sumber.isEmpty) return true;
    return sumber.every((v) => v.stok == 0);
  }

  Varian? get _varianCocok {
    if (_ukuranTerpilih == null || _warnaTerpilih == null) return null;
    try {
      return _daftarVarian.firstWhere(
        (v) => v.ukuran == _ukuranTerpilih && v.warna == _warnaTerpilih,
      );
    } catch (_) {
      return null;
    }
  }

  void _pilihUkuran(String ukuran) {
    _tampilan.perbarui(() {
      _ukuranTerpilih = ukuran;
      _pesanGalatAksi = null;
      // Jika warna sebelumnya tidak tersedia di ukuran baru, pilih warna pertama yang tersedia
      if (_warnaTerpilih != null) {
        final cocok = _daftarVarian.any(
          (v) => v.ukuran == ukuran && v.warna == _warnaTerpilih,
        );
        if (!cocok) {
          final opsiWarna = _daftarVarian
              .where((v) => v.ukuran == ukuran)
              .map((v) => v.warna)
              .toList();
          _warnaTerpilih = opsiWarna.isNotEmpty ? opsiWarna.first : null;
        }
      } else {
        final opsiWarna = _daftarVarian
            .where((v) => v.ukuran == ukuran)
            .map((v) => v.warna)
            .toList();
        _warnaTerpilih = opsiWarna.isNotEmpty ? opsiWarna.first : null;
      }

      // Pastikan kuantitas tidak melebihi stok varian baru
      final v = _varianCocok;
      if (v != null && v.stok > 0 && _jumlah > v.stok) {
        _jumlah = v.stok;
      }
    });
  }

  void _pilihWarna(String warna) {
    _tampilan.perbarui(() {
      _warnaTerpilih = warna;
      _pesanGalatAksi = null;
      final v = _varianCocok;
      if (v != null && v.stok > 0 && _jumlah > v.stok) {
        _jumlah = v.stok;
      }
    });
  }

  Future<void> _kirimAksi() async {
    final v = _varianCocok;
    if (v == null) {
      _tampilan.perbarui(() {
        _pesanGalatAksi = 'Silakan pilih ukuran dan warna terlebih dahulu.';
      });
      return;
    }

    if (v.stok <= 0) {
      _tampilan.perbarui(() {
        _pesanGalatAksi =
            'Stok untuk ukuran ${v.ukuran} warna ${v.warna} sedang habis.';
      });
      return;
    }

    if (_jumlah > v.stok) {
      _tampilan.perbarui(() {
        _pesanGalatAksi =
            'Jumlah diminta ($_jumlah) melebihi stok tersedia (${v.stok}).';
      });
      return;
    }

    _tampilan.perbarui(() {
      _sedangMemproses = true;
      _pesanGalatAksi = null;
    });

    final berhasil = await widget.onKonfirmasi(v, _jumlah);

    if (!mounted) return;

    _tampilan.perbarui(() {
      _sedangMemproses = false;
    });

    if (berhasil) {
      StatePengguna.sinkronkanKeranjang();
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        final produk = _produk;
        final varian = _varianCocok;
        final stokTersedia = varian != null && varian.stok > 0;
        final totalHarga = produk != null ? produk.harga * _jumlah : 0;

        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.panel),
            ),
            boxShadow: AppShadows.lift,
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar 40×4 radius 999 (§7)
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(
                      top: AppSpace.s12,
                      bottom: AppSpace.s8,
                    ),
                    width: 40,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                ),

                // Header modal
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s20,
                    vertical: AppSpace.s4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.mode == ModeModalVarian.ubah
                            ? 'Ubah varian item'
                            : 'Pilih varian',
                        style: AppText.h2.copyWith(fontSize: 18),
                      ),
                      CircleIconButton(
                        ikon: Icons.close_rounded,
                        tooltip: 'Tutup',
                        onTap: () => Navigator.of(context).pop(false),
                      ),
                    ],
                  ),
                ),

                // Content Body
                if (_memuatProduk)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                else if (_pesanGalatProduk != null)
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.s24),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 36,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _pesanGalatProduk!,
                            textAlign: TextAlign.center,
                            style: AppText.body,
                          ),
                          const SizedBox(height: AppSpace.s12),
                          TextButton(
                            onPressed: () {
                              if (widget.produk != null) {
                                _ambilRincianProduk(widget.produk!.id);
                              } else if (widget.produkId != null) {
                                _ambilRincianProduk(widget.produkId!);
                              }
                            },
                            child: Text(
                              'Coba lagi',
                              style: AppText.title.copyWith(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (produk != null)
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s20,
                        vertical: AppSpace.s8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Ringkasan produk: thumbnail + merek + nama + harga
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 64,
                                height: 80,
                                decoration: const BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  borderRadius: AppRadius.thumbAll,
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: FotoDummy.bangunGambar(
                                  url: produk.fotoUrl,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: AppSpace.s16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      produk.merek.isNotEmpty
                                          ? produk.merek
                                          : produk.kategori,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.caption,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      produk.nama,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.title,
                                    ),
                                    const SizedBox(height: AppSpace.s4),
                                    Text(
                                      formatRupiah(produk.harga),
                                      style: AppText.priceSmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: AppSpace.s20),

                          // 1. Pemilih Ukuran — chip pill (§6 CategoryChip)
                          Text('Ukuran', style: AppText.title),
                          const SizedBox(height: AppSpace.s12),
                          Wrap(
                            spacing: AppSpace.s8,
                            runSpacing: AppSpace.s8,
                            children: _daftarUkuran.map((ukuran) {
                              final dipilih = _ukuranTerpilih == ukuran;
                              final habis = _ukuranHabis(ukuran);

                              return _ChipVarian(
                                label: ukuran,
                                dipilih: dipilih,
                                habis: habis,
                                onTap: () => _pilihUkuran(ukuran),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: AppSpace.s20),

                          // 2. Pemilih Warna
                          Text('Warna', style: AppText.title),
                          const SizedBox(height: AppSpace.s12),
                          Wrap(
                            spacing: AppSpace.s8,
                            runSpacing: AppSpace.s8,
                            children: _daftarWarna.map((warna) {
                              final dipilih = _warnaTerpilih == warna;
                              final habis = _warnaHabis(warna);

                              return _ChipVarian(
                                label: warna,
                                dipilih: dipilih,
                                habis: habis,
                                titikWarna: true,
                                onTap: () => _pilihWarna(warna),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: AppSpace.s20),

                          // 3. Status stok & kuantitas
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Stok', style: AppText.label),
                                    const SizedBox(height: AppSpace.s4),
                                    if (varian != null)
                                      Row(
                                        children: [
                                          Icon(
                                            stokTersedia
                                                ? Icons
                                                      .check_circle_outline_rounded
                                                : Icons.cancel_outlined,
                                            size: 16,
                                            color: stokTersedia
                                                ? AppColors.success
                                                : AppColors.danger,
                                          ),
                                          const SizedBox(width: AppSpace.s4),
                                          Flexible(
                                            child: Text(
                                              stokTersedia
                                                  ? 'Tersedia ${varian.stok} unit'
                                                  : 'Stok habis',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppText.caption.copyWith(
                                                color: stokTersedia
                                                    ? AppColors.success
                                                    : AppColors.danger,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    else
                                      Text(
                                        'Pilih ukuran & warna',
                                        style: AppText.caption,
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('Kuantitas', style: AppText.label),
                                  const SizedBox(height: AppSpace.s8),
                                  QuantityStepper(
                                    nilai: _jumlah,
                                    maksimum: varian != null ? varian.stok : 99,
                                    enabled: stokTersedia,
                                    onUbah: (v) {
                                      _tampilan.perbarui(() {
                                        _jumlah = v;
                                        _pesanGalatAksi = null;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),

                          // Pesan galat aksi
                          if (_pesanGalatAksi != null) ...[
                            const SizedBox(height: AppSpace.s16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.s12,
                                vertical: AppSpace.s8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.danger.withValues(alpha: 0.08),
                                borderRadius: AppRadius.cardAll,
                                border: Border.all(
                                  color: AppColors.danger.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: AppColors.danger,
                                  ),
                                  const SizedBox(width: AppSpace.s8),
                                  Expanded(
                                    child: Text(
                                      _pesanGalatAksi!,
                                      style: AppText.caption.copyWith(
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: AppSpace.s20),
                        ],
                      ),
                    ),
                  ),

                // Tombol aksi bawah
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s20,
                    AppSpace.s8,
                    AppSpace.s20,
                    AppSpace.s12,
                  ),
                  child: PrimaryPillButton(
                    label: !stokTersedia
                        ? (varian != null && varian.stok == 0
                              ? 'Stok varian habis'
                              : 'Pilih ukuran & warna')
                        : (widget.mode == ModeModalVarian.ubah
                              ? 'Simpan perubahan'
                              : 'Tambah ke tas • ${formatRupiah(totalHarga)}'),
                    loading: _sedangMemproses,
                    onPressed:
                        (!stokTersedia || _sedangMemproses || _memuatProduk)
                        ? null
                        : _kirimAksi,
                    ikonAkhir: widget.mode == ModeModalVarian.ubah
                        ? Icons.check_rounded
                        : Icons.shopping_bag_outlined,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }
}

/// Chip varian pill: aktif `primary`/`onPrimary`, non-aktif `surfaceMuted`/
/// `onSurface`, habis dicoret. Haptic saat memilih (§8.3).
class _ChipVarian extends StatelessWidget {
  final String label;
  final bool dipilih;
  final bool habis;
  final bool titikWarna;
  final VoidCallback onTap;

  const _ChipVarian({
    required this.label,
    required this.dipilih,
    required this.habis,
    required this.onTap,
    this.titikWarna = false,
  });

  @override
  Widget build(BuildContext context) {
    final warnaTeks = habis
        ? AppColors.onSurfaceMuted
        : dipilih
        ? AppColors.onPrimary
        : AppColors.onSurface;

    return PressableScale(
      jenis: JenisTekan.chip,
      onTap: habis
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap();
            },
      semanticLabel: label,
      child: AnimatedContainer(
        duration: Motion.of(context).scaled(MotionDur.quick),
        curve: MotionCurve.enter,
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        decoration: BoxDecoration(
          color: habis
              ? AppColors.surfaceMuted.withValues(alpha: 0.6)
              : dipilih
              ? AppColors.primary
              : AppColors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (titikWarna) ...[
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: AppSpace.s8),
                decoration: BoxDecoration(
                  color: warnaTeks,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            Text(
              label,
              style: AppText.title.copyWith(
                fontSize: 13,
                color: warnaTeks,
                decoration: habis ? TextDecoration.lineThrough : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
