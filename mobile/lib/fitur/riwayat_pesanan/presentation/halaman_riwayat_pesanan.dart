import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../constants.dart';
import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/pesanan.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../services/layanan_fcm.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/circle_icon_button.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../../widgets/transisi_geser.dart';
import '../../../fitur/bukti_transaksi/presentation/halaman_bukti_transaksi.dart';
import '../../../fitur/keranjang/presentation/halaman_keranjang.dart';
import '../../lacak_pengiriman/presentation/halaman_lacak_pengiriman.dart';
import '../../auth/presentation/halaman_login.dart';
import '../../pembayaran/presentation/halaman_pembayaran.dart';
import '../../rincian_pesanan/presentation/halaman_rincian_pesanan.dart';
import '../data/riwayat_pesanan_repository_impl.dart';
import '../domain/kategori_pesanan.dart';
import '../domain/riwayat_pesanan_repository.dart';
import '../domain/usecases/beli_lagi.dart';
import '../domain/usecases/muat_riwayat_pesanan.dart';
import '../domain/usecases/periksa_pembayaran_tertunda.dart';
import 'riwayat_pesanan_controller.dart';

/// Halaman Pesanan Saya — daftar transaksi dengan tab Dalam Proses /
/// Selesai / Dibatalkan, pencarian, dan aksi kontekstual per status.
class HalamanRiwayatPesanan extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final RiwayatPesananRepository repositori;

  /// Interval pemuatan latar otomatis. Null = nonaktif (tes).
  final Duration? intervalMuatanLatar;

  const HalamanRiwayatPesanan({
    super.key,
    this.repositori = const RiwayatPesananRepositoryImpl(),
    this.intervalMuatanLatar = const Duration(seconds: 15),
  });

  @override
  State<HalamanRiwayatPesanan> createState() => _HalamanRiwayatPesananState();
}

class _HalamanRiwayatPesananState extends State<HalamanRiwayatPesanan> {
  late final RiwayatPesananController _c = RiwayatPesananController(
    muat: MuatRiwayatPesanan(widget.repositori),
    periksa: PeriksaPembayaranTertunda(widget.repositori),
    beliLagi: BeliLagi(widget.repositori),
    sudahLogin: () => StatePengguna.isLoggedInNotifier.value,
    sinkronkanTas: StatePengguna.sinkronkanKeranjang,
  );

  final TextEditingController _cariController = TextEditingController();
  bool _animasiMasuk = true;
  Timer? _timerOtomatis;

  @override
  void initState() {
    super.initState();
    StatePengguna.isLoggedInNotifier.addListener(_onAuthStatusBerubah);
    StatePengguna.tokenNotifier.addListener(_onAuthStatusBerubah);
    _c.mulai();
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
    final interval = widget.intervalMuatanLatar;
    if (interval != null) {
      _timerOtomatis = Timer.periodic(interval, (_) => _c.muatSenyap());
    }
    LayananFcm.sinyalPesanan.addListener(_saatSinyal);
  }

  void _saatSinyal() {
    if (mounted) _c.muatSenyap();
  }

  void _onAuthStatusBerubah() {
    if (mounted) _c.saatAuthBerubah();
  }

  @override
  void dispose() {
    _timerOtomatis?.cancel();
    LayananFcm.sinyalPesanan.removeListener(_saatSinyal);
    StatePengguna.isLoggedInNotifier.removeListener(_onAuthStatusBerubah);
    StatePengguna.tokenNotifier.removeListener(_onAuthStatusBerubah);
    _c.dispose();
    _cariController.dispose();
    super.dispose();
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
    ).then((_) => _c.muat());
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
    ).then((_) => _c.muat());
  }

  Future<void> _beliLagi(Pesanan pesanan) async {
    if ((pesanan.detail ?? []).isNotEmpty) {
      AppToast.tampilkan(
        context,
        pesan: 'Menambahkan produk ke tas belanja…',
        ikon: Icons.shopping_bag_outlined,
      );
    }

    final hasil = await _c.beliLagi(pesanan);
    if (!mounted) return;

    switch (hasil) {
      case Gagal(:final pesan):
        AppToast.tampilkan(
          context,
          pesan: pesan,
          ikon: Icons.error_outline_rounded,
          warnaIkon: AppColors.danger,
        );
      case Sukses(data: final berhasil) when berhasil > 0:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$berhasil produk berhasil dimasukkan ke tas belanja!',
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
      case Sukses():
        // Tidak ada yang masuk: arahkan langsung ke tas.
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
              Text(
                'ME Private Concierge',
                style: AppText.h2.copyWith(fontSize: 17),
              ),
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
      listenable: _c,
      builder: (context, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: StatePengguna.isLoggedInNotifier,
          builder: (context, isLoggedIn, _) {
            return AppScaffold(
              header: _bangunHeader(),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_c.modeCari) _bangunKolomPencarian(),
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
        const Expanded(child: Text('Pesanan Saya', style: AppText.h2)),
        TombolIkonHeader(
          ikon: Icons.refresh_rounded,
          tooltip: 'Segarkan Pesanan',
          onTap: _c.keadaan == KeadaanMuat.memuat ? null : _c.muat,
        ),
        TombolIkonHeader(
          ikon: _c.modeCari ? Icons.close_rounded : Icons.search_rounded,
          tooltip: 'Cari Pesanan',
          onTap: () {
            _c.alihkanCari();
            if (!_c.modeCari) _cariController.clear();
          },
        ),
        ValueListenableBuilder<int>(
          valueListenable: StatePengguna.jumlahKeranjangNotifier,
          builder: (context, jumlah, _) => TombolIkonHeader(
            ikon: Icons.shopping_bag_outlined,
            tooltip: 'Tas Belanja',
            onTap: () {
              Navigator.push(context, ruteGeser(const HalamanKeranjang()));
            },
            badge: jumlah > 0 ? LencanaHeader(jumlah: jumlah) : null,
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
        onChanged: _c.ubahKataKunci,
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
            _itemTab(
              TabPesanan.proses,
              'Dalam proses',
              _c.jumlahTab(TabPesanan.proses),
            ),
            const SizedBox(width: AppSpace.s8),
            _itemTab(
              TabPesanan.selesai,
              'Selesai',
              _c.jumlahTab(TabPesanan.selesai),
            ),
            const SizedBox(width: AppSpace.s8),
            _itemTab(
              TabPesanan.dibatalkan,
              'Dibatalkan',
              _c.jumlahTab(TabPesanan.dibatalkan),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemTab(TabPesanan key, String label, int count) {
    final aktif = _c.tab == key;
    return GestureDetector(
      onTap: () => _c.pilihTab(key),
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
          if (res == true && mounted) _c.muat();
        },
      );
    }

    switch (_c.keadaan) {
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
          pesan: _c.pesanGalat.isNotEmpty
              ? _c.pesanGalat
              : 'Gagal memuat pesanan.',
          onCobaLagi: _c.muat,
        );
      case KeadaanMuat.kosong:
      case KeadaanMuat.berhasil:
        final daftar = _c.tampil;
        if (daftar.isEmpty) {
          return _bangunEmptyTab();
        }

        final masuk = _animasiMasuk;
        return RefreshIndicator(
          onRefresh: _c.muat,
          color: AppColors.onSurface,
          child: ListView.separated(
            padding: const EdgeInsets.only(
              top: AppSpace.s8,
              bottom: AppSpace.bawah,
            ),
            itemCount: daftar.length + 1, // +1 untuk banner concierge di akhir
            separatorBuilder: (_, index) =>
                const SizedBox(height: AppSpace.s14),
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
                    Text(
                      _formatTanggal(pesanan.createdAt),
                      style: AppText.caption,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      '#${pesanan.nomorPesanan}',
                      style: AppText.title.copyWith(fontSize: 13),
                    ),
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
                    Text(
                      'Total pembayaran',
                      style: AppText.label.copyWith(color: AppColors.onSurface),
                    ),
                    Text(
                      formatRupiah(pesanan.total),
                      style: AppText.priceSmall.copyWith(fontSize: 17),
                    ),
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
                  ruteGeser(HalamanBuktiTransaksi(pesanan: pesanan)),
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

    switch (_c.tab) {
      case TabPesanan.selesai:
        ikon = Icons.check_circle_outline_rounded;
        judul = 'Belum ada pesanan selesai';
        deskripsi =
            'Pesanan yang telah Anda terima akan tercatat rapi di arsip ini.';
        break;
      case TabPesanan.dibatalkan:
        ikon = Icons.assignment_turned_in_outlined;
        judul = 'Tidak ada pesanan dibatalkan';
        deskripsi =
            'Seluruh pesanan Anda tercatat diproses dengan sempurna oleh Atelier ME tanpa pembatalan.';
        break;
      case TabPesanan.proses:
        ikon = Icons.shopping_bag_outlined;
        judul = 'Tidak ada pesanan aktif';
        deskripsi =
            'Anda sedang tidak memiliki pesanan yang dalam proses pengiriman.';
        break;
    }

    return RefreshIndicator(
      onRefresh: _c.muat,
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
              _c.setelUlang();
              _cariController.clear();
              _c.muat();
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
                      Text(
                        'Layanan asisten pelanggan 24/7',
                        style: AppText.caption,
                      ),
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
