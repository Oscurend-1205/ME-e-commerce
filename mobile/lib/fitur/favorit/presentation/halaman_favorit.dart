import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/produk.dart';
import '../../../services/layanan_api.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/kartu_produk.dart';
import '../../../widgets/modal_pilih_varian.dart';
import '../../../widgets/notifikasi_geser.dart';
import '../../keranjang/data/keranjang_repository_impl.dart';
import '../../keranjang/domain/usecases/tambah_ke_keranjang.dart';
import '../../keranjang/presentation/halaman_keranjang.dart';
import '../../rincian_produk/presentation/halaman_rincian_produk.dart';

/// Halaman Favorit: semua produk yang ditandai hati oleh pengguna.
///
/// Daftar ID tersimpan di [StatePengguna.wishlistNotifier] (tetap ada setelah
/// aplikasi ditutup); data produknya diambil dari katalog (tersedia offline
/// lewat cache).
class HalamanFavorit extends StatefulWidget {
  const HalamanFavorit({super.key});

  @override
  State<HalamanFavorit> createState() => _HalamanFavoritState();
}

class _HalamanFavoritState extends State<HalamanFavorit> {
  final TambahKeKeranjang _tambahKeKeranjang = const TambahKeKeranjang(
    KeranjangRepositoryImpl(),
  );

  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  String _pesanGalat = '';
  List<Produk> _katalog = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_muat());
  }

  Future<void> _muat() async {
    setState(() {
      _keadaan = KeadaanMuat.memuat;
      _pesanGalat = '';
    });

    final r = await LayananApi.ambilProduk();
    if (!mounted) return;

    if (r.berhasil && r.data is List) {
      setState(() {
        _katalog = (r.data as List)
            .whereType<Map<String, dynamic>>()
            .map(Produk.fromJson)
            .toList();
        _keadaan = KeadaanMuat.berhasil;
      });
    } else {
      setState(() {
        _pesanGalat = r.message.isNotEmpty
            ? r.message
            : 'Gagal memuat daftar favorit.';
        _keadaan = KeadaanMuat.galat;
      });
    }
  }

  void _bukaRincian(Produk produk) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanRincianProduk(produkId: produk.id),
      ),
    );
  }

  void _hapusDariFavorit(Produk produk) {
    StatePengguna.toggleWishlist(produk.id);
    NotifikasiGeser.tampilkan(
      context,
      pesan: '${produk.nama} dihapus dari favorit.',
      durasi: const Duration(milliseconds: 2200),
      labelAksi: 'BATAL',
      onAksi: () => StatePengguna.tambahWishlist(produk.id),
    );
  }

  Future<void> _tambahKeTas(Produk produk) async {
    await ModalPilihVarian.tampilkanTambah(
      context,
      produk: produk,
      onKonfirmasi: (varian, jumlah) async {
        final hasil = await _tambahKeKeranjang(
          produkId: produk.id,
          varianId: varian.id,
          jumlah: jumlah,
        );
        if (!mounted) return false;

        switch (hasil) {
          case final Sukses<void> sukses:
            unawaited(StatePengguna.sinkronkanKeranjang().catchError((_) {}));
            NotifikasiGeser.tampilkan(
              context,
              pesan: sukses.denganCatatanTertunda(
                '${produk.nama} (${varian.ukuran}, ${varian.warna}) x$jumlah berhasil ditambahkan ke Tas Belanja.',
              ),
              durasi: const Duration(milliseconds: 2200),
              labelAksi: 'LIHAT',
              onAksi: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HalamanKeranjang()),
              ),
            );
            return true;
          case Gagal(:final pesan):
            NotifikasiGeser.tampilkan(
              context,
              pesan: pesan,
              warnaLatar: TemaAplikasi.errorColor,
              durasi: const Duration(milliseconds: 2200),
            );
            return false;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      header: HeaderNavigasi(
        judul: 'Favorit',
        onKembali: () => Navigator.maybePop(context),
      ),
      bodyPadding: EdgeInsets.zero,
      body: ValueListenableBuilder<Set<int>>(
        valueListenable: StatePengguna.wishlistNotifier,
        builder: (context, ids, _) => _bangunIsi(ids),
      ),
    );
  }

  Widget _bangunIsi(Set<int> ids) {
    switch (_keadaan) {
      case KeadaanMuat.memuat:
        return _bangunSkeleton();
      case KeadaanMuat.galat:
        return AppErrorState(pesan: _pesanGalat, onCobaLagi: _muat);
      case KeadaanMuat.kosong:
      case KeadaanMuat.berhasil:
        final favorit = _katalog.where((p) => ids.contains(p.id)).toList();
        if (favorit.isEmpty) {
          return AppEmptyState(
            ikon: Icons.favorite_border_rounded,
            judul: 'Belum ada favorit',
            pesan: 'Ketuk ikon hati pada produk untuk menyimpannya di sini.',
            labelAksi: 'Jelajahi produk',
            onAksi: () => Navigator.maybePop(context),
          );
        }
        return RefreshIndicator(
          onRefresh: _muat,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.layar,
                    AppSpace.s8,
                    AppSpace.layar,
                    AppSpace.s16,
                  ),
                  child: Text(
                    '${favorit.length} produk tersimpan',
                    style: AppText.caption,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.layar,
                  0,
                  AppSpace.layar,
                  AppSpace.s24,
                ),
                sliver: SliverGrid.builder(
                  itemCount: favorit.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 20,
                    childAspectRatio: 0.51,
                  ),
                  itemBuilder: (context, i) {
                    final produk = favorit[i];
                    return KartuProduk(
                      produk: produk,
                      isWishlist: true,
                      onToggleWishlist: () => _hapusDariFavorit(produk),
                      onTambahKeranjang: () => _tambahKeTas(produk),
                      onTap: () => _bukaRincian(produk),
                    );
                  },
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _bangunSkeleton() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s8,
        AppSpace.layar,
        AppSpace.s24,
      ),
      itemCount: 4,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 20,
        childAspectRatio: 0.62,
      ),
      itemBuilder: (_, _) =>
          AppSkeleton.kotak(height: 260, radius: AppRadius.cardAll),
    );
  }
}
