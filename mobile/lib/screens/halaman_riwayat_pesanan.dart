import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../constants.dart';
import '../enums.dart';
import '../models/pesanan.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../services/layanan_api.dart';
import '../services/layanan_fcm.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_pengguna.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_states.dart';
import '../widgets/app_toast.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/foto_dummy.dart';
import '../widgets/komponen_header.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import '../widgets/transisi_geser.dart';
import 'halaman_bukti_transaksi.dart';
import 'halaman_keranjang.dart';
import 'halaman_lacak_pengiriman.dart';
import 'halaman_login.dart';
import 'halaman_pembayaran.dart';
import 'halaman_rincian_pesanan.dart';

/// Halaman Pesanan Saya — daftar transaksi dengan tab Dalam Proses /
/// Selesai / Dibatalkan, pencarian, dan aksi kontekstual per status.
class HalamanRiwayatPesanan extends StatefulWidget {
  const HalamanRiwayatPesanan({super.key});

  @override
  State<HalamanRiwayatPesanan> createState() => _HalamanRiwayatPesananState();
}

class _HalamanRiwayatPesananState extends State<HalamanRiwayatPesanan> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  String _pesanGalat = '';
  List<Pesanan> _daftarSemuaPesanan = [];

  // Penanda agar pemuatan otomatis hanya dijalankan sekali,
  // sehingga daftar kosong tetap menampilkan empty state (bukan memuat terus).
  bool _sudahMemuatPertama = false;

  // Tab: 'proses' (Dalam Proses), 'selesai' (Selesai), 'dibatalkan' (Dibatalkan)
  String _tabAktif = 'proses';

  // Fitur Pencarian
  bool _modeCari = false;
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    StatePengguna.isLoggedInNotifier.addListener(_onAuthStatusBerubah);
    StatePengguna.tokenNotifier.addListener(_onAuthStatusBerubah);
    if (StatePengguna.isLoggedInNotifier.value) {
      _muatPesanan();
    } else {
      _keadaan = KeadaanMuat.kosong;
    }
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
    _timerOtomatis = Timer.periodic(const Duration(seconds: 15), (_) {
      _saatSinyal();
    });
    LayananFcm.sinyalPesanan.addListener(_saatSinyal);
  }

  void _saatSinyal() {
    if (mounted && _keadaan == KeadaanMuat.berhasil) {
      _muatPesanan(senyap: true);
    }
  }

  Timer? _timerOtomatis;

  void _onAuthStatusBerubah() {
    if (!mounted) return;
    if (StatePengguna.isLoggedInNotifier.value) {
      _muatPesanan();
    } else {
      _tampilan.perbarui(() {
        _daftarSemuaPesanan = [];
        _keadaan = KeadaanMuat.kosong;
      });
    }
  }

  @override
  void dispose() {
    _timerOtomatis?.cancel();
    LayananFcm.sinyalPesanan.removeListener(_saatSinyal);
    _tampilan.dispose();
    StatePengguna.isLoggedInNotifier.removeListener(_onAuthStatusBerubah);
    StatePengguna.tokenNotifier.removeListener(_onAuthStatusBerubah);
    _cariController.dispose();
    super.dispose();
  }

  Future<void> _muatPesanan({bool senyap = false}) async {
    if (!StatePengguna.isLoggedInNotifier.value) {
      _tampilan.perbarui(() {
        _keadaan = KeadaanMuat.kosong;
      });
      return;
    }

    if (!senyap) {
      _tampilan.perbarui(() {
        _keadaan = KeadaanMuat.memuat;
        _sudahMemuatPertama = true;
      });
    }

    final respon = await LayananApi.ambilRiwayatPesanan();

    if (!mounted) return;

    if (senyap) {
      if (respon.berhasil && respon.data is List) {
        final daftar = (respon.data as List)
            .map((p) => Pesanan.fromJson(p as Map<String, dynamic>))
            .toList();
        final lama = {for (final p in _daftarSemuaPesanan) p.id: p.status};
        final sama =
            lama.length == daftar.length &&
            daftar.every((p) => lama[p.id] == p.status);
        if (!sama) {
          _tampilan.perbarui(() {
            _daftarSemuaPesanan = daftar;
            _keadaan = KeadaanMuat.berhasil;
          });
        }
      }
      return;
    }

    if (respon.berhasil && respon.data is List) {
      final daftar = (respon.data as List)
          .map((p) => Pesanan.fromJson(p as Map<String, dynamic>))
          .toList();
      _tampilan.perbarui(() {
        _daftarSemuaPesanan = daftar;
        _keadaan = KeadaanMuat.berhasil;
      });

      // Cek status pembayaran untuk pesanan yang masih menunggu pembayaran
      _cekStatusPembayaranBerkala(daftar);
    } else {
      _tampilan.perbarui(() {
        _keadaan = KeadaanMuat.galat;
        _pesanGalat = respon.message;
      });
    }
  }

  Future<void> _cekStatusPembayaranBerkala(List<Pesanan> daftar) async {
    for (final pesanan in daftar) {
      if (pesanan.status.toLowerCase() == 'menunggu_pembayaran' &&
          pesanan.snapToken != null &&
          pesanan.snapToken!.isNotEmpty) {
        try {
          final respon = await LayananApi.cekStatusPembayaran(
            pesanan.nomorPesanan,
          );
          if (respon.berhasil && respon.data != null) {
            final data = respon.data as Map<String, dynamic>;
            final statusPesanan = data['status_pesanan'] as String? ?? '';
            // Jika status berubah, reload seluruh daftar pesanan
            if (statusPesanan != 'menunggu_pembayaran' && mounted) {
              _muatPesanan();
              break;
            }
          }
        } catch (_) {
          // Abaikan error silent check
        }
      }
    }
  }

  // Filter Kategori Tab
  List<Pesanan> get _pesananProses => _daftarSemuaPesanan.where((p) {
    final s = p.status.toLowerCase();
    return s == 'menunggu_verifikasi' ||
        s == 'menunggu_pembayaran' ||
        s == 'menunggu_konfirmasi' ||
        s == 'dibayar' ||
        s == 'diproses' ||
        s == 'dikirim';
  }).toList();

  List<Pesanan> get _pesananSelesai => _daftarSemuaPesanan.where((p) {
    return p.status.toLowerCase() == 'selesai';
  }).toList();

  List<Pesanan> get _pesananDibatalkan => _daftarSemuaPesanan.where((p) {
    return p.status.toLowerCase() == 'dibatalkan';
  }).toList();

  List<Pesanan> get _pesananTampil {
    List<Pesanan> hasil;
    switch (_tabAktif) {
      case 'selesai':
        hasil = _pesananSelesai;
        break;
      case 'dibatalkan':
        hasil = _pesananDibatalkan;
        break;
      case 'proses':
      default:
        hasil = _pesananProses;
        break;
    }

    if (_kataKunci.trim().isNotEmpty) {
      final q = _kataKunci.toLowerCase().trim();
      hasil = hasil.where((p) {
        final matchNomor = p.nomorPesanan.toLowerCase().contains(q);
        final matchKurir = (p.namaKurir ?? '').toLowerCase().contains(q);
        final matchItem =
            p.detail?.any((d) => d.namaProduk.toLowerCase().contains(q)) ??
            false;
        return matchNomor || matchKurir || matchItem;
      }).toList();
    }

    return hasil;
  }

  String _formatTanggal(String? tanggalStr) {
    if (tanggalStr == null || tanggalStr.isEmpty) return 'Hari Ini';
    try {
      final dt = DateTime.parse(tanggalStr);
      return DateFormat('d MMMM y', 'id_ID').format(dt);
    } catch (_) {
      return tanggalStr;
    }
  }

  void _bukaRincian(Pesanan pesanan) {
    Navigator.push(
      context,
      ruteGeser(HalamanRincianPesanan(pesananId: pesanan.id)),
    ).then((_) => _muatPesanan());
  }

  void _bayarSekarang(Pesanan pesanan) {
    // Selalu buka halaman pembayaran resmi Midtrans Snap
    Navigator.push(
      context,
      ruteGeser(
        HalamanPembayaran(
          pesananId: pesanan.id,
          snapToken: pesanan.snapToken ?? '',
          redirectUrl: pesanan.redirectUrl,
          qrUrl: pesanan.qrUrl,
          qrString: pesanan.qrString,
          nomorPesanan: pesanan.nomorPesanan,
          total: pesanan.total,
        ),
      ),
    ).then((_) => _muatPesanan());
  }

  Future<void> _beliLagi(Pesanan pesanan) async {
    final items = pesanan.detail ?? [];
    if (items.isEmpty) {
      AppToast.tampilkan(
        context,
        pesan: 'Detail produk tidak tersedia untuk dipesan ulang.',
        ikon: Icons.error_outline_rounded,
        warnaIkon: AppColors.danger,
      );
      return;
    }

    // Tampilkan snackbar memuat
    AppToast.tampilkan(
      context,
      pesan: 'Menambahkan produk ke tas belanja…',
      ikon: Icons.shopping_bag_outlined,
    );

    int berhasilCount = 0;
    for (final item in items) {
      if (item.produkId != null && item.varianId != null) {
        final res = await LayananApi.tambahKeKeranjang(
          produkId: item.produkId!,
          varianId: item.varianId!,
          jumlah: item.jumlah > 0 ? item.jumlah : 1,
        );
        if (res.berhasil) berhasilCount++;
      }
    }

    await StatePengguna.sinkronkanKeranjang();

    if (!mounted) return;

    if (berhasilCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$berhasilCount produk berhasil dimasukkan ke tas belanja!',
          ),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'LIHAT TAS',
            textColor: AppColors.onPrimary,
            onPressed: () {
              Navigator.push(context, ruteGeser(const HalamanKeranjang()));
            },
          ),
        ),
      );
    } else {
      // Navigasi langsung ke keranjang
      Navigator.push(context, ruteGeser(const HalamanKeranjang()));
    }
  }

  void _lacakPengirimanRajaOngkir(Pesanan pesanan) {
    Navigator.push(
      context,
      ruteGeser(HalamanLacakPengiriman(pesanan: pesanan)),
    );
  }

  void _hubungiConcierge() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.panelAll),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ME Private Concierge', style: AppText.h2.copyWith(fontSize: 17)),
              const SizedBox(height: AppSpace.s12),
              Text(
                'Asisten pribadi Atelier ME siap melayani kebutuhan Anda 24/7:',
                style: AppText.body.copyWith(
                  color: AppColors.onSurfaceMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpace.s14),
              Text(
                '• Layanan Pelanggan: +62 812-3456-7890\n• Email: concierge@atelier-me.com\n• Penyesuaian Ukuran & Pengiriman Prioritas',
                style: AppText.body.copyWith(height: 1.6),
              ),
              const SizedBox(height: AppSpace.s24),
              Center(
                child: SecondaryPillButton(
                  label: 'Tutup',
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: StatePengguna.isLoggedInNotifier,
          builder: (context, isLoggedIn, _) {
            // Jika sudah login tetapi pesanan belum pernah dimuat, muat otomatis.
            // Penanda _sudahMemuatPertama mencegah pemuatan berulang saat daftar
            // memang kosong (tanpa pesanan), agar empty state tetap tampil.
            if (isLoggedIn &&
                !_sudahMemuatPertama &&
                _keadaan != KeadaanMuat.memuat) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted &&
                    StatePengguna.isLoggedInNotifier.value &&
                    !_sudahMemuatPertama &&
                    _keadaan != KeadaanMuat.memuat) {
                  _muatPesanan();
                }
              });
            }

            return AppScaffold(
              header: _bangunHeader(),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_modeCari) _bangunKolomPencarian(),
                  _bangunTabBar(),
                  Expanded(child: _bangunKonten()),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // 1. Header Brand dengan logo + aksi refresh/cari/keranjang
  Widget _bangunHeader() {
    return Row(
      children: [
        GestureDetector(
          onTap: () {},
          child: Image.asset(
            'assets/images/logo.png',
            height: 28,
            fit: BoxFit.contain,
            semanticLabel: 'ME',
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        const Expanded(
          child: Text('Pesanan Saya', style: AppText.h2),
        ),
        TombolIkonHeader(
          ikon: Icons.refresh_rounded,
          tooltip: 'Segarkan Pesanan',
          onTap: _keadaan == KeadaanMuat.memuat ? null : _muatPesanan,
        ),
        const SizedBox(width: AppSpace.s8),
        TombolIkonHeader(
          ikon: _modeCari ? Icons.close_rounded : Icons.search_rounded,
          tooltip: 'Cari Pesanan',
          onTap: () {
            _tampilan.perbarui(() {
              _modeCari = !_modeCari;
              if (!_modeCari) {
                _cariController.clear();
                _kataKunci = '';
              }
            });
          },
        ),
        const SizedBox(width: AppSpace.s8),
        ValueListenableBuilder<int>(
          valueListenable: StatePengguna.jumlahKeranjangNotifier,
          builder: (context, jumlah, _) => TombolIkonHeader(
            ikon: Icons.shopping_bag_outlined,
            tooltip: 'Tas Belanja',
            onTap: () {
              Navigator.push(
                context,
                ruteGeser(const HalamanKeranjang()),
              );
            },
            badge: jumlah > 0
                ? Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      jumlah > 9 ? '9+' : '$jumlah',
                      style: const TextStyle(
                        color: AppColors.onPrimary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }

  // 2. Bar Pencarian
  Widget _bangunKolomPencarian() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.layar,
        AppSpace.s8,
        AppSpace.layar,
        AppSpace.s8,
      ),
      child: TextField(
        controller: _cariController,
        autofocus: true,
        style: AppText.body.copyWith(color: AppColors.onSurface),
        decoration: InputDecoration(
          hintText: 'Cari nomor pesanan, produk, atau kurir…',
          hintStyle: AppText.caption,
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.onSurfaceMuted,
          ),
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
          enabledBorder: OutlineInputBorder(
            borderRadius: AppRadius.cardAll,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppRadius.cardAll,
            borderSide: const BorderSide(color: AppColors.primary),
          ),
        ),
        onChanged: (val) {
          _tampilan.perbarui(() {
            _kataKunci = val;
          });
        },
      ),
    );
  }

  // 3. Tab Bar pill: Dalam Proses / Selesai / Dibatalkan
  Widget _bangunTabBar() {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _itemTab('proses', 'Dalam proses', _pesananProses.length),
            const SizedBox(width: AppSpace.s8),
            _itemTab('selesai', 'Selesai', _pesananSelesai.length),
            const SizedBox(width: AppSpace.s8),
            _itemTab('dibatalkan', 'Dibatalkan', _pesananDibatalkan.length),
          ],
        ),
      ),
    );
  }

  Widget _itemTab(String key, String label, int count) {
    final aktif = _tabAktif == key;
    return GestureDetector(
      onTap: () {
        _tampilan.perbarui(() {
          _tabAktif = key;
        });
      },
      child: AnimatedContainer(
        duration: MotionDur.quick,
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        decoration: BoxDecoration(
          color: aktif ? AppColors.primary : AppColors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppText.title.copyWith(
                fontSize: 13,
                color: aktif ? AppColors.onPrimary : AppColors.onSurface,
              ),
            ),
            const SizedBox(width: AppSpace.s6),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s8,
                vertical: AppSpace.s2,
              ),
              decoration: BoxDecoration(
                color: aktif
                    ? AppColors.onPrimary.withValues(alpha: 0.2)
                    : AppColors.surface,
                borderRadius: AppRadius.pillAll,
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: aktif ? AppColors.onPrimary : AppColors.onSurfaceMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 4. Konten daftar pesanan
  Widget _bangunKonten() {
    if (!StatePengguna.isLoggedInNotifier.value) {
      return AppEmptyState(
        ikon: Icons.lock_outline_rounded,
        judul: 'Masuk diperlukan',
        pesan:
            'Silakan masuk untuk melihat riwayat pesanan dan status pengiriman Anda.',
        labelAksi: 'Masuk',
        onAksi: () async {
          final res = await Navigator.push<bool>(
            context,
            ruteGeser(const HalamanLogin()),
          );
          if (res == true && mounted) _muatPesanan();
        },
      );
    }

    switch (_keadaan) {
      case KeadaanMuat.memuat:
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: AppSpace.s16),
            for (var i = 0; i < 3; i++) ...[
              AppSkeleton.kotak(height: 220, radius: AppRadius.cardAll),
              const SizedBox(height: AppSpace.s14),
            ],
          ],
        );
      case KeadaanMuat.galat:
        return AppErrorState(
          pesan: _pesanGalat.isNotEmpty
              ? _pesanGalat
              : 'Gagal memuat pesanan.',
          onCobaLagi: _muatPesanan,
        );
      case KeadaanMuat.kosong:
      case KeadaanMuat.berhasil:
        final daftar = _pesananTampil;
        if (daftar.isEmpty) {
          return _bangunEmptyTab();
        }

        final masuk = _animasiMasuk;
        return RefreshIndicator(
          onRefresh: _muatPesanan,
          color: AppColors.onSurface,
          child: ListView.separated(
            padding: const EdgeInsets.only(
              top: AppSpace.s8,
              bottom: AppSpace.bawah,
            ),
            itemCount: daftar.length + 1, // +1 untuk banner concierge di akhir
            separatorBuilder: (_, index) => const SizedBox(height: AppSpace.s14),
            itemBuilder: (context, index) {
              if (index == daftar.length) {
                return _bangunConciergeDanFilosofi();
              }
              return FadeSlideIn(
                aktif: masuk,
                delay: MotionDur.staggerKartu * (index % 8),
                dari: const Offset(0, 18),
                child: _bangunKartuPesanan(daftar[index]),
              );
            },
          ),
        );
    }
  }

  // 5. Kartu pesanan
  Widget _bangunKartuPesanan(Pesanan pesanan) {
    final status = pesanan.status.toLowerCase();
    final items = pesanan.detail ?? [];
    final firstItem = items.isNotEmpty ? items.first : null;
    final totalItem = items.fold<int>(0, (t, d) => t + d.jumlah);
    final sisaItem = totalItem > 1 ? totalItem - 1 : 0;

    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A. Header meta: tanggal, nomor, badge status
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s16,
              AppSpace.s14,
              AppSpace.s16,
              AppSpace.s12,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_formatTanggal(pesanan.createdAt), style: AppText.caption),
                    const SizedBox(height: AppSpace.s2),
                    Text('#${pesanan.nomorPesanan}', style: AppText.title.copyWith(fontSize: 13)),
                  ],
                ),
                _bangunBadgeStatus(status),
              ],
            ),
          ),

          // B. Preview produk
          if (firstItem != null)
            InkWell(
              onTap: () => _bukaRincian(pesanan),
              child: Container(
                color: AppColors.surfaceMuted.withValues(alpha: 0.5),
                padding: const EdgeInsets.all(AppSpace.s12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.thumbAll,
                      child: SizedBox(
                        width: 72,
                        height: 88,
                        child: FotoDummy.bangunGambar(
                          url:
                              firstItem.gambar != null &&
                                  firstItem.gambar!.isNotEmpty
                              ? (firstItem.gambar!.startsWith('http')
                                    ? firstItem.gambar!
                                    : '${Konstan.storageUrl}/${firstItem.gambar}')
                              : '${Konstan.storageUrl}/1.jpg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            firstItem.namaProduk,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            '${firstItem.warna} • Ukuran ${firstItem.ukuran} • ${firstItem.jumlah} item',
                            style: AppText.caption,
                          ),
                          if (sisaItem > 0) ...[
                            const SizedBox(height: AppSpace.s6),
                            Text(
                              '+$sisaItem item lainnya',
                              style: AppText.caption.copyWith(
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // C. Banner kurir
          _bangunBannerKurir(pesanan),

          const Divider(height: 1, color: AppColors.divider),

          // D. Total + aksi
          Padding(
            padding: const EdgeInsets.all(AppSpace.s16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total pembayaran', style: AppText.label.copyWith(color: AppColors.onSurface)),
                    Text(formatRupiah(pesanan.total), style: AppText.priceSmall.copyWith(fontSize: 17)),
                  ],
                ),
                const SizedBox(height: AppSpace.s14),
                _bangunTombolAksi(pesanan),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Badge status pill
  Widget _bangunBadgeStatus(String status) {
    Color warna;
    String teks;
    bool adaPulse = false;

    switch (status) {
      case 'dikirim':
        warna = AppColors.success;
        teks = 'Sedang dikirim';
        adaPulse = true;
        break;
      case 'diproses':
        warna = AppColors.info;
        teks = 'Diproses';
        adaPulse = true;
        break;
      case 'menunggu_verifikasi':
        warna = const Color(0xFFC77700);
        teks = 'Verifikasi COD';
        adaPulse = true;
        break;
      case 'menunggu_pembayaran':
        warna = const Color(0xFFC77700);
        teks = 'Menunggu bayar';
        adaPulse = true;
        break;
      case 'menunggu_konfirmasi':
        warna = AppColors.info;
        teks = 'Konfirmasi dana';
        break;
      case 'dibayar':
        warna = AppColors.onSurface;
        teks = 'Sudah dibayar';
        break;
      case 'selesai':
        warna = AppColors.success;
        teks = 'Selesai diterima';
        break;
      case 'dibatalkan':
        warna = AppColors.danger;
        teks = 'Dibatalkan';
        break;
      default:
        warna = AppColors.onSurfaceMuted;
        teks = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s10,
        vertical: AppSpace.s4,
      ),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: warna.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (adaPulse)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: AppSpace.s6),
              decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
            ),
          Text(
            teks,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }

  // Banner kurir
  Widget _bangunBannerKurir(Pesanan pesanan) {
    final status = pesanan.status.toLowerCase();
    final kurirNama = pesanan.namaKurir ?? 'Kurir Concierge ME';

    String statusTeks;
    if (status == 'dikirim') {
      statusTeks =
          'Paket dalam perjalanan. Estimasi tiba: Besok (Sebelum 18:00 WIB)';
    } else if (status == 'diproses') {
      statusTeks = 'Tahap Quality Inspection & Pengemasan Eksklusif Atelier';
    } else if (status == 'menunggu_pembayaran') {
      statusTeks = 'Menunggu pembayaran selesai sebelum pengiriman diproses';
    } else if (status == 'selesai') {
      statusTeks = 'Pesanan telah diterima oleh Klien dengan sempurna';
    } else {
      statusTeks = 'Pengiriman dibatalkan';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s10,
      ),
      color: AppColors.surfaceMuted.withValues(alpha: 0.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.local_shipping_outlined,
            size: 18,
            color: AppColors.onSurface,
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kurirNama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(fontSize: 13),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(statusTeks, style: AppText.caption.copyWith(height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Tombol aksi kontekstual
  Widget _bangunTombolAksi(Pesanan pesanan) {
    final status = pesanan.status.toLowerCase();

    if (status == 'menunggu_pembayaran') {
      return Row(
        children: [
          Expanded(
            child: _TombolAksiKecil(
              label: 'Detail',
              primer: false,
              onTap: () => _bukaRincian(pesanan),
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: _TombolAksiKecil(
              label: 'Bayar sekarang',
              primer: true,
              onTap: () => _bayarSekarang(pesanan),
            ),
          ),
        ],
      );
    }

    if (status == 'dikirim') {
      return Row(
        children: [
          Expanded(
            child: _TombolAksiKecil(
              label: 'Detail',
              primer: false,
              onTap: () => _bukaRincian(pesanan),
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: _TombolAksiKecil(
              label: 'Lacak',
              primer: true,
              onTap: () => _lacakPengirimanRajaOngkir(pesanan),
            ),
          ),
        ],
      );
    }

    if (status == 'selesai') {
      return Row(
        children: [
          Expanded(
            child: _TombolAksiKecil(
              label: 'Bukti',
              primer: false,
              onTap: () {
                Navigator.push(
                  context,
                  ruteGeser(const HalamanBuktiTransaksi()),
                );
              },
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: _TombolAksiKecil(
              label: 'Beli lagi',
              primer: true,
              onTap: () => _beliLagi(pesanan),
            ),
          ),
        ],
      );
    }

    // Default (diproses / dibatalkan / lainnya)
    return SecondaryPillButton(
      label: 'Rincian & bantuan',
      onPressed: () => _bukaRincian(pesanan),
    );
  }

  // 6. Empty state per tab
  Widget _bangunEmptyTab() {
    IconData ikon;
    String judul;
    String deskripsi;

    switch (_tabAktif) {
      case 'selesai':
        ikon = Icons.check_circle_outline_rounded;
        judul = 'Belum ada pesanan selesai';
        deskripsi =
            'Pesanan yang telah Anda terima akan tercatat rapi di arsip ini.';
        break;
      case 'dibatalkan':
        ikon = Icons.assignment_turned_in_outlined;
        judul = 'Tidak ada pesanan dibatalkan';
        deskripsi =
            'Seluruh pesanan Anda tercatat diproses dengan sempurna oleh Atelier ME tanpa pembatalan.';
        break;
      case 'proses':
      default:
        ikon = Icons.shopping_bag_outlined;
        judul = 'Tidak ada pesanan aktif';
        deskripsi =
            'Anda sedang tidak memiliki pesanan yang dalam proses pengiriman.';
        break;
    }

    return RefreshIndicator(
      onRefresh: _muatPesanan,
      color: AppColors.onSurface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        children: [
          const SizedBox(height: AppSpace.s40),
          AppEmptyState(
            ikon: ikon,
            judul: judul,
            pesan: deskripsi,
            labelAksi: 'Lihat semua pesanan',
            onAksi: () {
              _tampilan.perbarui(() {
                _tabAktif = 'proses';
                _modeCari = false;
                _kataKunci = '';
                _cariController.clear();
              });
              _muatPesanan();
            },
          ),
        ],
      ),
    );
  }

  // 7. Banner concierge di akhir daftar
  Widget _bangunConciergeDanFilosofi() {
    return FadeSlideIn(
      aktif: _animasiMasuk,
      dari: const Offset(0, 16),
      child: SoftCard(
        padding: const EdgeInsets.all(AppSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    size: 20,
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ME Private Concierge', style: AppText.title),
                      Text('Layanan asisten pelanggan 24/7', style: AppText.caption),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s12),
            Text(
              'Memerlukan bantuan pengiriman khusus, perubahan alamat pengantaran, atau jadwal penyesuaian ukuran pakaian? Asisten mode pribadi kami siap mendampingi Anda.',
              style: AppText.caption.copyWith(height: 1.5),
            ),
            const SizedBox(height: AppSpace.s14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: _hubungiConcierge,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Hubungi concierge',
                        style: AppText.caption.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: AppSpace.s4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: AppColors.onSurface,
                      ),
                    ],
                  ),
                ),
                Text('Respon < 5 menit', style: AppText.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol aksi kompak di dalam kartu pesanan — sedikit lebih kecil dari
/// pill standar, tetap ramping dua kolom.
class _TombolAksiKecil extends StatelessWidget {
  final String label;
  final bool primer;
  final VoidCallback onTap;

  const _TombolAksiKecil({
    required this.label,
    required this.primer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: primer ? AppColors.primary : AppColors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.title.copyWith(
              fontSize: 13,
              color: primer ? AppColors.onPrimary : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
