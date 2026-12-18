import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../enums.dart';
import '../../../models/pesanan.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/page_transitions.dart';
import '../data/bukti_transaksi_repository_impl.dart';
import '../domain/bukti_transaksi_repository.dart';
import '../domain/usecases/ambil_bukti_pesanan.dart';
import '../domain/usecases/ambil_daftar_bukti.dart';
import 'bukti_transaksi_controller.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_states.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/format_rupiah.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../../widgets/transisi_geser.dart';
import '../../auth/presentation/halaman_login.dart';

/// Bukti transaksi dari data pesanan asli.
///
/// - Dengan [pesanan] (mis. dari tombol "Bukti" di riwayat): menampilkan bukti
///   pesanan itu, rincian lengkap diambil ulang dari server.
/// - Tanpa [pesanan] (dari halaman profil): menampilkan daftar pesanan yang
///   sudah punya bukti; ketuk salah satunya untuk membuka buktinya.
class HalamanBuktiTransaksi extends StatefulWidget {
  final Pesanan? pesanan;

  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final BuktiTransaksiRepository repositori;

  const HalamanBuktiTransaksi({
    super.key,
    this.pesanan,
    this.repositori = const BuktiTransaksiRepositoryImpl(),
  });

  @override
  State<HalamanBuktiTransaksi> createState() => _HalamanBuktiTransaksiState();
}

class _HalamanBuktiTransaksiState extends State<HalamanBuktiTransaksi> {
  late final BuktiTransaksiController _c = BuktiTransaksiController(
    ambilBukti: AmbilBuktiPesanan(widget.repositori),
    ambilDaftar: AmbilDaftarBukti(widget.repositori),
    pesanan: widget.pesanan,
  );

  @override
  void initState() {
    super.initState();
    if (StatePengguna.isLoggedInNotifier.value) _c.muat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => ValueListenableBuilder<bool>(
        valueListenable: StatePengguna.isLoggedInNotifier,
        builder: (context, isLoggedIn, _) {
          if (!isLoggedIn) {
            return AppScaffold(
              header: _header(),
              body: AppEmptyState(
                ikon: Icons.lock_outline_rounded,
                judul: 'Masuk diperlukan',
                pesan: 'Silakan masuk untuk melihat bukti transaksi Anda.',
                labelAksi: 'Masuk sekarang',
                onAksi: () => Navigator.push(
                  context,
                  fadeThroughRoute(const HalamanLogin()),
                ),
              ),
            );
          }

          switch (_c.keadaan) {
            case KeadaanMuat.memuat:
              return AppScaffold(
                header: _header(),
                body: const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            case KeadaanMuat.galat:
              return AppScaffold(
                header: _header(),
                body: AppErrorState(
                  pesan: _c.pesanGalat.isNotEmpty
                      ? _c.pesanGalat
                      : 'Gagal memuat bukti transaksi.',
                  onCobaLagi: _c.muat,
                ),
              );
            case KeadaanMuat.kosong:
              return AppScaffold(
                header: _header(),
                body: const AppEmptyState(
                  ikon: Icons.receipt_long_outlined,
                  judul: 'Belum ada bukti transaksi',
                  pesan:
                      'Bukti akan muncul setelah pesanan Anda dibayar atau diproses.',
                ),
              );
            case KeadaanMuat.berhasil:
              return _c.modeSatu || _c.pesanan != null && _c.daftar.isEmpty
                  ? _bangunBukti(_c.pesanan!)
                  : _bangunDaftar();
          }
        },
      ),
    );
  }

  Widget _header() => HeaderNavigasi(
    judul: 'Bukti transaksi',
    onKembali: () => Navigator.maybePop(context),
  );

  // ---------------------------------------------------------------------
  // Mode daftar (dari halaman profil)
  // ---------------------------------------------------------------------

  Widget _bangunDaftar() {
    return AppScaffold(
      header: _header(),
      body: RefreshIndicator(
        onRefresh: _c.muat,
        color: AppColors.primary,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.layar,
            AppSpace.s8,
            AppSpace.layar,
            AppSpace.s24,
          ),
          itemCount: _c.daftar.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s12),
          itemBuilder: (context, i) {
            final p = _c.daftar[i];
            return FadeSlideIn(
              dari: const Offset(0, 14),
              child: SoftCard(
                padding: const EdgeInsets.all(AppSpace.s14),
                onTap: () => Navigator.push(
                  context,
                  ruteGeser(HalamanBuktiTransaksi(pesanan: p)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        color: AppColors.onSurface,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nomorPesanan,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: AppSpace.s2),
                          Text(
                            '${_formatTanggal(p.createdAt)} · ${_labelPembayaran(p)}',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatRupiah(p.total),
                      style: AppText.body.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Mode satu pesanan
  // ---------------------------------------------------------------------

  Widget _bangunBukti(Pesanan p) {
    final lunas = _labelPembayaran(p).startsWith('Lunas');
    final warna = lunas ? AppColors.success : AppColors.onSurfaceMuted;
    final item = p.detail ?? const <DetailPesanan>[];

    return AppScaffold(
      header: _header(),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          FadeSlideIn(
            dari: const Offset(0, 20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          lunas
                              ? Icons.check_circle_rounded
                              : Icons.schedule_rounded,
                          color: warna,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Expanded(
                          child: Text(
                            _judulStatus(p),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: warna,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s16),
                    GestureDetector(
                      onTap: () => _salin(p.nomorPesanan, 'Nomor pesanan'),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              p.nomorPesanan,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.s8),
                          const Icon(
                            Icons.copy_rounded,
                            size: 15,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                    _barisInfo('Nominal', formatRupiah(p.total)),
                    _barisInfo(
                      'Tanggal',
                      _formatTanggal(p.createdAt, waktu: true),
                    ),
                    _barisInfo('Metode', p.metodePembayaran ?? '-'),
                    _barisInfo('Pembayaran', _labelPembayaran(p)),
                    _barisInfo('Status pesanan', _labelStatusPesanan(p.status)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
            child: FadeSlideIn(
              delay: MotionDur.staggerJudul,
              dari: const Offset(0, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.isNotEmpty) ...[
                    Text('Rincian pembelian', style: AppText.title),
                    const SizedBox(height: AppSpace.s12),
                    SoftCard(
                      child: Column(
                        children: [
                          for (final d in item) _barisItem(d),
                          const Divider(height: AppSpace.s24),
                          _barisInfo('Subtotal', formatRupiah(p.subtotal)),
                          if (p.diskon > 0)
                            _barisInfo(
                              'Diskon ${p.kodePromo ?? ''}'.trim(),
                              '-${formatRupiah(p.diskon)}',
                            ),
                          _barisInfo('Ongkos kirim', formatRupiah(p.ongkir)),
                          _barisInfo(
                            'Biaya penanganan',
                            formatRupiah(p.biayaPenanganan),
                          ),
                          _barisInfo(
                            'Total',
                            formatRupiah(p.total),
                            tebal: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                  ],
                  Text('Pengiriman', style: AppText.title),
                  const SizedBox(height: AppSpace.s12),
                  SoftCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _barisInfo('Penerima', p.namaPenerima),
                        if (p.namaKurir != null && p.namaKurir!.isNotEmpty)
                          _barisInfo('Kurir', p.namaKurir!),
                        if (p.nomorResi != null && p.nomorResi!.isNotEmpty)
                          GestureDetector(
                            onTap: () => _salin(p.nomorResi!, 'Nomor resi'),
                            child: _barisInfo('No. resi', p.nomorResi!),
                          ),
                        const SizedBox(height: AppSpace.s4),
                        Text('Alamat', style: AppText.caption),
                        const SizedBox(height: AppSpace.s4),
                        Text(
                          p.alamat,
                          style: AppText.body.copyWith(
                            color: AppColors.onSurface,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.s24),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomPanel: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
        child: PrimaryPillButton(
          label: 'Salin ringkasan bukti',
          ikonAkhir: Icons.copy_rounded,
          onPressed: () => _salin(_ringkasan(p), 'Ringkasan bukti'),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Pembantu
  // ---------------------------------------------------------------------

  void _salin(String teks, String nama) {
    Clipboard.setData(ClipboardData(text: teks));
    AppToast.tampilkan(
      context,
      pesan: '$nama disalin.',
      ikon: Icons.copy_rounded,
    );
  }

  String _ringkasan(Pesanan p) {
    final b = StringBuffer()
      ..writeln('BUKTI TRANSAKSI - TOKO ME')
      ..writeln('No. pesanan : ${p.nomorPesanan}')
      ..writeln('Tanggal     : ${_formatTanggal(p.createdAt, waktu: true)}')
      ..writeln('Metode      : ${p.metodePembayaran ?? '-'}')
      ..writeln('Pembayaran  : ${_labelPembayaran(p)}');
    for (final d in p.detail ?? const <DetailPesanan>[]) {
      b.writeln(
        '- ${d.namaProduk}${_varian(d)} x${d.jumlah} = ${formatRupiah(d.subtotal)}',
      );
    }
    b
      ..writeln('Subtotal    : ${formatRupiah(p.subtotal)}')
      ..writeAll([
        if (p.diskon > 0) 'Diskon      : -${formatRupiah(p.diskon)}\n',
      ])
      ..writeln('Ongkir      : ${formatRupiah(p.ongkir)}')
      ..writeln('Penanganan  : ${formatRupiah(p.biayaPenanganan)}')
      ..writeln('TOTAL       : ${formatRupiah(p.total)}');
    if (p.nomorResi != null && p.nomorResi!.isNotEmpty) {
      b.writeln('No. resi    : ${p.nomorResi}');
    }
    return b.toString().trimRight();
  }

  static String _varian(DetailPesanan d) {
    final bagian = [d.ukuran, d.warna].where((e) => e.isNotEmpty).join(', ');
    return bagian.isEmpty ? '' : ' ($bagian)';
  }

  static String _formatTanggal(String? s, {bool waktu = false}) {
    if (s == null || s.isEmpty) return '-';
    try {
      final dt = DateTime.parse(s).toLocal();
      return DateFormat(
        waktu ? 'd MMM y, HH:mm' : 'd MMM y',
        'id_ID',
      ).format(dt);
    } catch (_) {
      return s;
    }
  }

  /// Label pembayaran dari status & metode pesanan.
  static String _labelPembayaran(Pesanan p) {
    final s = p.status.toLowerCase();
    if (s == 'dibatalkan') return 'Dibatalkan';
    if (s.startsWith('menunggu')) return 'Menunggu pembayaran';
    if (p.isCod && s != 'selesai') return 'Bayar di tempat (COD)';
    return 'Lunas';
  }

  static String _judulStatus(Pesanan p) {
    final label = _labelPembayaran(p);
    if (label == 'Lunas') return 'Pembayaran telah diverifikasi';
    if (label.startsWith('Bayar di tempat')) {
      return 'Dibayar saat barang diterima';
    }
    return label;
  }

  static String _labelStatusPesanan(String status) {
    switch (status.toLowerCase()) {
      case 'dibayar':
        return 'Dibayar';
      case 'diproses':
        return 'Sedang diproses';
      case 'dikirim':
        return 'Sedang dikirim';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  Widget _barisItem(DetailPesanan d) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.namaProduk,
                  style: AppText.body.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${_varian(d).replaceAll(RegExp(r'^ \(|\)$'), '')}'
                  '${_varian(d).isEmpty ? '' : ' · '}'
                  '${d.jumlah} x ${formatRupiah(d.hargaSatuan)}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Text(
            formatRupiah(d.subtotal),
            style: AppText.body.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _barisInfo(String label, String value, {bool tebal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(width: AppSpace.s16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.body.copyWith(
                color: AppColors.onSurface,
                fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
