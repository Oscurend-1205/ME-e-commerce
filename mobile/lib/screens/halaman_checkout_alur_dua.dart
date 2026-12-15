import 'package:material_ui/material_ui.dart';

import '../enums.dart';
import '../models/alamat.dart';
import '../models/estimasi_checkout.dart';
import '../models/keranjang.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../services/layanan_api.dart';
import '../theme.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/transisi_geser.dart';
import '../widgets/widget_stepper_checkout.dart';
import 'halaman_checkout_alur_tiga.dart';
import 'halaman_tambah_alamat.dart';
import '../services/state_alamat.dart';
import '../services/state_pengguna.dart';
import '../services/pengendali_tampilan.dart';

/// Halaman Checkout Alur 02 — Pilih Alamat & Kurir
/// Desain mengikuti cek-checkout2.html (list alamat + kurir, bukan form)
class HalamanCheckoutAlurDua extends StatefulWidget {
  final DataKeranjang dataKeranjang;
  final List<int> selectedItemIds;
  final List<Kurir> daftarKurir;
  final List<MetodePembayaran> daftarMetode;

  const HalamanCheckoutAlurDua({
    super.key,
    required this.dataKeranjang,
    required this.selectedItemIds,
    required this.daftarKurir,
    required this.daftarMetode,
  });

  @override
  State<HalamanCheckoutAlurDua> createState() => _HalamanCheckoutAlurDuaState();
}

class _HalamanCheckoutAlurDuaState extends State<HalamanCheckoutAlurDua> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  /// Alamat yang dipakai sekali untuk checkout ini (tidak disimpan ke buku alamat).
  final List<Alamat> _alamatSekaliPakai = [];

  /// Buku alamat akun (server) + alamat sekali pakai.
  List<Alamat> get _daftarAlamat => [...StateAlamat.daftar, ..._alamatSekaliPakai];

  Alamat? _alamatTerpilih;
  Kurir? _kurirTerpilih;
  List<Kurir> _daftarKurirRajaOngkir = [];
  bool _sedangMuatOngkir = false;
  String? _pesanOngkir;
  EstimasiCheckout? _estimasiCheckout;
  KeadaanMuat _keadaanEstimasi = KeadaanMuat.memuat;
  JenisGalat _jenisGalatEstimasi = JenisGalat.tidakDiketahui;
  String? _pesanGalatEstimasi;
  int _nomorPermintaanEstimasi = 0;
  bool _kemasHadiah = false;
  final TextEditingController _kartuUcapanController = TextEditingController();

  String get _pesanTampilanGalatEstimasi {
    switch (_jenisGalatEstimasi) {
      case JenisGalat.tidakAdaSambungan:
        return 'Tidak dapat terhubung ke server. Periksa koneksi Anda.';
      case JenisGalat.batasWaktu:
        return 'Server tidak merespons. Silakan coba lagi.';
      case JenisGalat.validasi422:
      case JenisGalat.bentrok409:
        return _pesanGalatEstimasi ?? 'Estimasi belum tersedia.';
      case JenisGalat.server500:
        return 'Terjadi kesalahan pada server. Silakan coba lagi.';
      case JenisGalat.tidakDiketahui:
        return 'Estimasi tidak dapat dimuat. Silakan coba lagi.';
    }
  }

  @override
  void initState() {
    super.initState();
    _alamatTerpilih = StateAlamat.alamatUtama;
    _kurirTerpilih = widget.daftarKurir.isNotEmpty
        ? widget.daftarKurir.first
        : null;
    _muatEstimasiCheckout();
    _muatOngkirRajaOngkir();
    // Segarkan buku alamat dari server; pilih alamat utama bila belum ada pilihan.
    StateAlamat.muat().then((_) => _sinkronkanAlamatTerpilih());
  }

  void _sinkronkanAlamatTerpilih() {
    if (!mounted) return;
    final daftar = _daftarAlamat;
    final masihAda = _alamatTerpilih != null &&
        daftar.any((a) => a.id == _alamatTerpilih!.id);
    if (masihAda) return;
    final sebelumnya = _alamatTerpilih?.kotaId;
    _tampilan.perbarui(() => _alamatTerpilih = StateAlamat.alamatUtama);
    if (_alamatTerpilih?.kotaId != sebelumnya) _muatOngkirRajaOngkir();
  }

  List<Kurir> get _daftarKurirAktif => _daftarKurirRajaOngkir.isNotEmpty
      ? _daftarKurirRajaOngkir
      : widget.daftarKurir;

  int get _beratTotalGram {
    final totalQty = widget.dataKeranjang.items
        .where((i) => widget.selectedItemIds.contains(i.id))
        .fold<int>(0, (sum, i) => sum + i.jumlah);
    return (totalQty > 0 ? totalQty : 1) * 500;
  }

  Future<void> _muatOngkirRajaOngkir() async {
    final kotaId = _alamatTerpilih?.kotaId;
    if (kotaId == null || kotaId.isEmpty) {
      _tampilan.perbarui(() {
        _daftarKurirRajaOngkir = [];
        _pesanOngkir = null;
      });
      return;
    }

    final fallbackId =
        widget.daftarKurir.isNotEmpty ? widget.daftarKurir.first.id : 1;

    _tampilan.perbarui(() {
      _sedangMuatOngkir = true;
      _pesanOngkir = null;
    });

    final respon = await LayananApi.cekOngkir(
      destination: kotaId,
      weight: _beratTotalGram,
    );

    if (!mounted) return;

    if (respon.berhasil && respon.data is List && (respon.data as List).isNotEmpty) {
      final opsi = (respon.data as List)
          .whereType<Map<String, dynamic>>()
          .map((json) => Kurir.dariRajaOngkir(json, fallbackKurirId: fallbackId))
          .toList()
        ..sort((a, b) => a.tarif.compareTo(b.tarif));

      _tampilan.perbarui(() {
        _daftarKurirRajaOngkir = opsi;
        _kurirTerpilih = opsi.first;
        _sedangMuatOngkir = false;
        _pesanOngkir =
            'Tarif real-time RajaOngkir (${_alamatTerpilih?.kotaNama ?? 'Tujuan'})';
      });
      _muatEstimasiCheckout();
    } else {
      _tampilan.perbarui(() {
        _daftarKurirRajaOngkir = [];
        _sedangMuatOngkir = false;
        _pesanOngkir = 'Menggunakan tarif kurir standar toko.';
      });
    }
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _kartuUcapanController.dispose();
    super.dispose();
  }

  Future<void> _muatEstimasiCheckout() async {
    final kurir = _kurirTerpilih;
    if (kurir == null) {
      _tampilan.perbarui(() {
        _keadaanEstimasi = KeadaanMuat.kosong;
        _estimasiCheckout = null;
        _pesanGalatEstimasi = null;
      });
      return;
    }

    final nomorPermintaan = ++_nomorPermintaanEstimasi;
    _tampilan.perbarui(() {
      _keadaanEstimasi = KeadaanMuat.memuat;
      _pesanGalatEstimasi = null;
      _estimasiCheckout = null;
    });

    final respon = await LayananApi.estimasiCheckout(
      kurirId: kurir.id,
      itemKeranjangIds: widget.selectedItemIds,
      ongkirRajaOngkir: kurir.isRajaOngkir ? kurir.tarif : null,
    );

    if (!mounted || nomorPermintaan != _nomorPermintaanEstimasi) return;

    _tampilan.perbarui(() {
      if (respon.berhasil && respon.data != null) {
        _estimasiCheckout = respon.data;
        _keadaanEstimasi = KeadaanMuat.berhasil;
      } else {
        _jenisGalatEstimasi = tentukanJenisGalat(respon.code);
        _pesanGalatEstimasi = respon.message;
        _keadaanEstimasi = KeadaanMuat.galat;
      }
    });
  }

  Future<void> _tambahAlamat() async {
    // Form menyimpan ke buku alamat (server) kecuali pengguna memilih sekali pakai.
    final alamatBaru = await Navigator.push<Alamat>(
      context,
      ruteGeser(const HalamanTambahAlamat(tampilkanOpsiSimpan: true)),
    );

    if (alamatBaru == null || !mounted) return;

    _tampilan.perbarui(() {
      if (!alamatBaru.tersimpanDiServer) {
        _alamatSekaliPakai.add(alamatBaru);
      }
      _alamatTerpilih = alamatBaru;
    });
    _muatOngkirRajaOngkir();
  }

  Future<void> _ubahAlamat(Alamat alamat) async {
    final hasil = await Navigator.push<Alamat>(
      context,
      ruteGeser(HalamanTambahAlamat(alamatAwal: alamat)),
    );
    if (hasil == null || !mounted) return;
    _tampilan.perbarui(() {
      final i = _alamatSekaliPakai.indexWhere((a) => a.id == alamat.id);
      if (i >= 0) {
        // Alamat sekali pakai yang diubah kini tersimpan di buku alamat
        if (hasil.tersimpanDiServer) {
          _alamatSekaliPakai.removeAt(i);
        } else {
          _alamatSekaliPakai[i] = hasil;
        }
      }
      _alamatTerpilih = hasil;
    });
    _muatOngkirRajaOngkir();
  }

  void _lanjutKePembayaran() {
    if (_alamatTerpilih == null || _kurirTerpilih == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih alamat dan kurir terlebih dahulu.'),
          backgroundColor: TemaAplikasi.primary,
        ),
      );
      return;
    }

    final estimasi = _estimasiCheckout;
    if (estimasi == null) {
      _muatEstimasiCheckout();
      return;
    }

    Navigator.push(
      context,
      ruteGeser(
        HalamanCheckoutAlurTiga(
          dataKeranjang: widget.dataKeranjang,
          estimasiCheckout: estimasi,
          selectedItemIds: widget.selectedItemIds,
          kurirTerpilih: _kurirTerpilih,
          alamatTerpilih: _alamatTerpilih!,
          daftarMetode: widget.daftarMetode,
          kemasHadiah: _kemasHadiah,
          kartuUcapan: _kartuUcapanController.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _tampilan,
        StateAlamat.daftarNotifier,
        StateAlamat.memuatNotifier,
      ]),
      builder: (context, _) {
    return Scaffold(
      backgroundColor: TemaAplikasi.surfaceBright,
      body: _bangunKonten(),
      bottomNavigationBar: _bangunBilahBawah(),
    );
  },
    );
  }

  // 1. Header Bar & Stepper (Langkah 02)
  Widget _bangunHeader() {
    return Container(
      width: double.infinity,
      color: TemaAplikasi.surfaceBright,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(2),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_back,
                            size: 18,
                            color: TemaAplikasi.secondary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Kembali ke Review Pesanan',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                              color: TemaAplikasi.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text(
                    'LANGKAH 02 / 03',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Pengiriman & Alamat',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  color: TemaAplikasi.primary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Pilih alamat tujuan dan kurir eksklusif untuk pesanan Anda',
                style: TextStyle(
                  fontSize: 12,
                  color: TemaAplikasi.secondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              const WidgetStepperCheckout(langkahAktif: 2),
            ],
          ),
        ),
      ),
    );
  }

  // 2. Section: ALAMAT PENERIMA
  Widget _bangunAlamatPenerima() {
    return Container(
      color: TemaAplikasi.surfaceWhite,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 18,
                    color: TemaAplikasi.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'ALAMAT PENERIMA',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _tambahAlamat,
                child: const Text(
                  '+ TAMBAH BARU',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: TemaAplikasi.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ValueListenableBuilder<String>(
            valueListenable: StatePengguna.namaUserNotifier,
            builder: (context, nama, _) => Text(
              'Pemesan: $nama${StatePengguna.emailUserNotifier.value.isNotEmpty ? ' · ${StatePengguna.emailUserNotifier.value}' : ''}',
              style: const TextStyle(
                fontSize: 11,
                color: TemaAplikasi.secondary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_daftarAlamat.isEmpty && StateAlamat.memuatNotifier.value)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: TemaAplikasi.primary,
                ),
              ),
            )
          else if (_daftarAlamat.isEmpty)
            _bangunAlamatKosong()
          else
            ..._daftarAlamat.map((alamat) => _bangunKartuAlamat(alamat)),
        ],
      ),
    );
  }

  Widget _bangunAlamatKosong() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: TemaAplikasi.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Buku alamat Anda masih kosong.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: TemaAplikasi.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tambahkan alamat pengiriman. Alamat akan tersimpan di akun Anda dan bisa dipakai lagi pada pesanan berikutnya.',
            style: TextStyle(fontSize: 12, color: TemaAplikasi.secondary, height: 1.4),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _tambahAlamat,
            icon: const Icon(Icons.add_location_alt_outlined, size: 18),
            label: const Text('TAMBAH ALAMAT'),
          ),
        ],
      ),
    );
  }

  Widget _bangunKartuAlamat(Alamat alamat) {
    final terpilih = _alamatTerpilih?.id == alamat.id;

    return InkWell(
      onTap: () {
        _tampilan.perbarui(() {
          _alamatTerpilih = alamat;
        });
        _muatOngkirRajaOngkir();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        color: terpilih
            ? TemaAplikasi.surfaceLight
            : TemaAplikasi.surfaceContainerLow,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: terpilih
                    ? TemaAplikasi.primary
                    : TemaAplikasi.surfaceWhite,
                border: Border.all(
                  color: terpilih
                      ? TemaAplikasi.primary
                      : TemaAplikasi.surfaceContainerHigh,
                  width: 2,
                ),
              ),
              child: terpilih
                  ? Center(
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: TemaAplikasi.onPrimary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        alamat.nama,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: TemaAplikasi.primary,
                        ),
                      ),
                      if (alamat.utama)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          color: TemaAplikasi.primary,
                          child: const Text(
                            'UTAMA',
                            style: TextStyle(
                              fontSize: 9,
                              letterSpacing: 1.2,
                              color: TemaAplikasi.onPrimary,
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        color: TemaAplikasi.surfaceContainerHigh,
                        child: Text(
                          alamat.label.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.2,
                            color: TemaAplikasi.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alamat.telepon,
                    style: const TextStyle(
                      fontSize: 12,
                      color: TemaAplikasi.secondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alamat.alamat,
                    style: const TextStyle(
                      fontSize: 12,
                      color: TemaAplikasi.primary,
                      height: 1.4,
                    ),
                  ),
                  if (alamat.kotaId == null || alamat.kotaId!.isEmpty) ...[
                    const SizedBox(height: 4),
                    const Text(
                      'Kota RajaOngkir belum dipilih — ongkir memakai tarif standar. Ketuk UBAH untuk melengkapi.',
                      style: TextStyle(fontSize: 11, color: TemaAplikasi.errorColor, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
            if (alamat.tersimpanDiServer || _alamatSekaliPakai.contains(alamat))
              InkWell(
                onTap: () => _ubahAlamat(alamat),
                child: const Padding(
                  padding: EdgeInsets.only(left: 8, top: 2),
                  child: Text(
                    'UBAH',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 3. Section: PILIHAN KURIR PENGIRIMAN
  Widget _bangunPilihanKurir() {
    final daftarKurir = _daftarKurirAktif;
    if (daftarKurir.isEmpty && !_sedangMuatOngkir) {
      return const SizedBox.shrink();
    }

    return Container(
      color: TemaAplikasi.surfaceWhite,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.local_shipping,
                    size: 18,
                    color: TemaAplikasi.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'PILIHAN KURIR PENGIRIMAN',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                ],
              ),
              Text(
                _sedangMuatOngkir
                    ? 'Menghitung...'
                    : '${daftarKurir.length} Opsi Tersedia',
                style: const TextStyle(
                  fontSize: 10,
                  color: TemaAplikasi.mutedGray,
                ),
              ),
            ],
          ),
          if (_pesanOngkir != null) ...[
            const SizedBox(height: 6),
            Text(
              _pesanOngkir!,
              style: const TextStyle(
                fontSize: 11,
                color: TemaAplikasi.secondary,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_sedangMuatOngkir)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: TemaAplikasi.primary,
                ),
              ),
            )
          else
            ...daftarKurir.map((kurir) => _bangunKartuKurir(kurir)),
        ],
      ),
    );
  }

  Widget _bangunKartuKurir(Kurir kurir) {
    final terpilih = _kurirTerpilih?.id == kurir.id &&
        _kurirTerpilih?.nama == kurir.nama &&
        _kurirTerpilih?.tarif == kurir.tarif;
    final estimasi = kurir.tarif == 0 ? 'GRATIS' : formatRupiah(kurir.tarif);

    return InkWell(
      onTap: () {
        _tampilan.perbarui(() {
          _kurirTerpilih = kurir;
        });
        _muatEstimasiCheckout();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        color: terpilih
            ? TemaAplikasi.surfaceLight
            : TemaAplikasi.surfaceContainerLow,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: terpilih
                    ? TemaAplikasi.primary
                    : TemaAplikasi.surfaceWhite,
                border: Border.all(
                  color: terpilih
                      ? TemaAplikasi.primary
                      : TemaAplikasi.surfaceContainerHigh,
                  width: 2,
                ),
              ),
              child: terpilih
                  ? Center(
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: TemaAplikasi.onPrimary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          kurir.nama,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: TemaAplikasi.primary,
                          ),
                        ),
                      ),
                      if (kurir.id == widget.daftarKurir.first.id)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          color: TemaAplikasi.primary,
                          child: const Text(
                            'EKSKLUSIF',
                            style: TextStyle(
                              fontSize: 9,
                              letterSpacing: 1.2,
                              color: TemaAplikasi.onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    kurir.wilayah.isNotEmpty
                        ? 'Wilayah ${kurir.wilayah}'
                        : 'Layanan prioritas ME Atelier',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pengiriman ${kurir.nama} dengan estimasi tiba ${kurir.tarif == 0 ? 'Besok' : '2-3 Hari Kerja'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: TemaAplikasi.secondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  estimasi,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: TemaAplikasi.primary,
                  ),
                ),
                if (kurir.tarif > 0)
                  const Text(
                    'Rp 0',
                    style: TextStyle(
                      fontSize: 10,
                      color: TemaAplikasi.mutedGray,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 4. Section: LAYANAN ME GIFTING (OPSIONAL)
  Widget _bangunLayananGift() {
    return Container(
      color: TemaAplikasi.surfaceWhite,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.card_giftcard_outlined,
                    size: 18,
                    color: TemaAplikasi.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'KEMAS SEBAGAI HADIAH',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                ],
              ),
              Switch(
                value: _kemasHadiah,
                onChanged: (value) {
                  _tampilan.perbarui(() {
                    _kemasHadiah = value;
                  });
                },
                activeThumbColor: TemaAplikasi.onPrimary,
                activeTrackColor: TemaAplikasi.primary,
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Kotak pita sutra hitam ME Signature dan kertas tisu atelier (Bebas Biaya)',
            style: TextStyle(fontSize: 11, color: TemaAplikasi.secondary),
          ),
          if (_kemasHadiah) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _kartuUcapanController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Tuliskan pesan kartu ucapan khusus (opsional)...',
                hintStyle: const TextStyle(
                  fontSize: 11,
                  color: TemaAplikasi.mutedGray,
                ),
                filled: true,
                fillColor: TemaAplikasi.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(2),
                  borderSide: const BorderSide(
                    color: TemaAplikasi.surfaceContainerHigh,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(2),
                  borderSide: const BorderSide(
                    color: TemaAplikasi.surfaceContainerHigh,
                  ),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
              style: const TextStyle(fontSize: 12, color: TemaAplikasi.primary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bangunKonten() {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _bangunHeader(),
        const SizedBox(height: 8),
        _bangunAlamatPenerima(),
        const SizedBox(height: 8),
        _bangunPilihanKurir(),
        const SizedBox(height: 8),
        _bangunLayananGift(),
        const SizedBox(height: 80),
      ],
    );
  }

  // 6. Sticky Bottom Checkout Action Panel
  Widget _bangunBilahBawah() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: TemaAplikasi.surfaceWhite,
        border: const Border(
          top: BorderSide(color: TemaAplikasi.surfaceContainerHigh),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL TAGIHAN',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: TemaAplikasi.mutedGray,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (_keadaanEstimasi == KeadaanMuat.memuat)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else if (_keadaanEstimasi == KeadaanMuat.berhasil &&
                        _estimasiCheckout != null)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            formatRupiah(_estimasiCheckout!.total),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.3,
                              color: TemaAplikasi.primary,
                              height: 1.2,
                            ),
                          ),
                          if (_estimasiCheckout!.ongkir == 0) ...[
                            const SizedBox(width: 8),
                            const Text(
                              '(BEBAS ONGKIR)',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: TemaAplikasi.primary,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ],
                      )
                    else if (_keadaanEstimasi == KeadaanMuat.kosong)
                      const Text(
                        'Pilih kurir untuk melihat estimasi.',
                        style: TextStyle(
                          fontSize: 11,
                          color: TemaAplikasi.mutedGray,
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _pesanTampilanGalatEstimasi,
                            style: const TextStyle(
                              fontSize: 11,
                              color: TemaAplikasi.errorColor,
                            ),
                          ),
                          TextButton(
                            onPressed: _muatEstimasiCheckout,
                            child: const Text('Coba hitung ulang'),
                          ),
                        ],
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'ESTIMASI TIBA',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: TemaAplikasi.secondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _kurirTerpilih?.tarif == 0
                          ? 'Besok Sore (Concierge)'
                          : '2-3 Hari Kerja',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: TemaAplikasi.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed:
                    _keadaanEstimasi != KeadaanMuat.berhasil ||
                        _estimasiCheckout == null
                    ? null
                    : _lanjutKePembayaran,
                style: ElevatedButton.styleFrom(
                  backgroundColor: TemaAplikasi.primary,
                  foregroundColor: TemaAplikasi.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'LANJUT KE PEMBAYARAN',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 2.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
