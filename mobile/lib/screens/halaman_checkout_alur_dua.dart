import 'package:material_ui/material_ui.dart';

import '../enums.dart';
import '../models/alamat.dart';
import '../models/estimasi_checkout.dart';
import '../models/keranjang.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../services/layanan_api.dart';
import '../services/state_alamat.dart';
import '../services/state_pengguna.dart';
import '../services/pengendali_tampilan.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/format_rupiah.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import '../widgets/transisi_geser.dart';
import '../widgets/widget_stepper_checkout.dart';
import 'halaman_checkout_alur_tiga.dart';
import 'halaman_tambah_alamat.dart';

/// Checkout Alur 02 — Alamat & kurir (design_mobile.md): header Navigasi +
/// stepper, kartu alamat/kurir radio-style SoftCard, switch kemas hadiah,
/// panel aksi bawah dengan estimasi total.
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

  bool _animasiMasuk = true;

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
    Future.delayed(MotionDur.reveal * 2, () {
      if (mounted) _animasiMasuk = false;
    });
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
      AppToast.tampilkan(
        context,
        pesan: 'Pilih alamat dan kurir terlebih dahulu.',
        ikon: Icons.info_outline_rounded,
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
        return AppScaffold(
          header: HeaderNavigasi(
            judul: 'Pengiriman',
            onKembali: () => Navigator.pop(context),
          ),
          body: _bangunKonten(),
          bottomPanel: _bangunPanelBawah(),
        );
      },
    );
  }

  Widget _bangunKonten() {
    final masuk = _animasiMasuk;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Stepper
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: WidgetStepperCheckout(langkahAktif: 2),
        ),
        const SizedBox(height: AppSpace.s8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
          child: FadeSlideIn(
            aktif: masuk,
            dari: const Offset(0, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Alamat & pengiriman', style: AppText.h2.copyWith(fontSize: 20)),
                const SizedBox(height: AppSpace.s4),
                Text(
                  'Pilih alamat tujuan dan kurir untuk pesanan Anda',
                  style: AppText.body,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s24),
        _bangunAlamatPenerima(masuk),
        const SizedBox(height: AppSpace.s24),
        _bangunPilihanKurir(masuk),
        const SizedBox(height: AppSpace.s24),
        _bangunLayananGift(masuk),
        const SizedBox(height: AppSpace.s24),
      ],
    );
  }

  // Section: alamat penerima
  Widget _bangunAlamatPenerima(bool masuk) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      child: FadeSlideIn(
        aktif: masuk,
        delay: MotionDur.staggerJudul,
        dari: const Offset(0, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JudulSection(
              judul: 'Alamat penerima',
              aksi: '+ Tambah baru',
              onAksi: _tambahAlamat,
            ),
            const SizedBox(height: AppSpace.s4),
            ValueListenableBuilder<String>(
              valueListenable: StatePengguna.namaUserNotifier,
              builder: (context, nama, _) => Text(
                'Pemesan: $nama${StatePengguna.emailUserNotifier.value.isNotEmpty ? ' · ${StatePengguna.emailUserNotifier.value}' : ''}',
                style: AppText.caption,
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            if (_daftarAlamat.isEmpty && StateAlamat.memuatNotifier.value)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpace.s20),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              )
            else if (_daftarAlamat.isEmpty)
              _bangunAlamatKosong()
            else
              ..._daftarAlamat.map((alamat) => _bangunKartuAlamat(alamat)),
          ],
        ),
      ),
    );
  }

  Widget _bangunAlamatKosong() {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Buku alamat masih kosong',
            style: AppText.title.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            'Tambahkan alamat pengiriman. Alamat akan tersimpan di akun Anda dan bisa dipakai lagi.',
            style: AppText.caption.copyWith(height: 1.4),
          ),
          const SizedBox(height: AppSpace.s12),
          SizedBox(
            height: 44,
            child: SecondaryPillButton(
              label: 'Tambah alamat',
              ikon: Icons.add_location_alt_outlined,
              onPressed: _tambahAlamat,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bangunKartuAlamat(Alamat alamat) {
    final terpilih = _alamatTerpilih?.id == alamat.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: PressableScale(
        jenis: JenisTekan.kartu,
        onTap: () {
          _tampilan.perbarui(() {
            _alamatTerpilih = alamat;
          });
          _muatOngkirRajaOngkir();
        },
        semanticLabel: 'Pilih alamat ${alamat.nama}',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: terpilih ? AppColors.primary.withValues(alpha: 0.06) : AppColors.surface,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: terpilih ? AppColors.primary : AppColors.divider,
              width: terpilih ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s4),
                child: _RadioDot(terpilih: terpilih),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpace.s8,
                      runSpacing: AppSpace.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          alamat.nama,
                          style: AppText.title,
                        ),
                        if (alamat.utama)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s8,
                              vertical: 2,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              'UTAMA',
                              style: AppText.label.copyWith(
                                color: AppColors.onPrimary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            alamat.label.toUpperCase(),
                            style: AppText.label.copyWith(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(alamat.telepon, style: AppText.caption),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      alamat.alamat,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(height: 1.4),
                    ),
                    if (alamat.kotaId == null || alamat.kotaId!.isEmpty) ...[
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        'Kota RajaOngkir belum dipilih — ongkir memakai tarif standar. Ketuk Ubah untuk melengkapi.',
                        style: AppText.caption.copyWith(
                          color: AppColors.danger,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (alamat.tersimpanDiServer || _alamatSekaliPakai.contains(alamat))
                PressableText(
                  label: 'Ubah',
                  onTap: () => _ubahAlamat(alamat),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Section: pilihan kurir
  Widget _bangunPilihanKurir(bool masuk) {
    final daftarKurir = _daftarKurirAktif;
    if (daftarKurir.isEmpty && !_sedangMuatOngkir) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      child: FadeSlideIn(
        aktif: masuk,
        delay: MotionDur.staggerJudul * 2,
        dari: const Offset(0, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JudulSection(
              judul: 'Kurir pengiriman',
              aksi: _sedangMuatOngkir
                  ? 'Menghitung…'
                  : '${daftarKurir.length} opsi',
            ),
            const SizedBox(height: AppSpace.s4),
            if (_pesanOngkir != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s8),
                child: Text(_pesanOngkir!, style: AppText.caption),
              ),
            const SizedBox(height: AppSpace.s8),
            if (_sedangMuatOngkir)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpace.s20),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              )
            else
              ...daftarKurir.map((kurir) => _bangunKartuKurir(kurir)),
          ],
        ),
      ),
    );
  }

  Widget _bangunKartuKurir(Kurir kurir) {
    final terpilih = _kurirTerpilih?.id == kurir.id &&
        _kurirTerpilih?.nama == kurir.nama &&
        _kurirTerpilih?.tarif == kurir.tarif;
    final estimasi = kurir.tarif == 0 ? 'GRATIS' : formatRupiah(kurir.tarif);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: PressableScale(
        jenis: JenisTekan.kartu,
        onTap: () {
          _tampilan.perbarui(() {
            _kurirTerpilih = kurir;
          });
          _muatEstimasiCheckout();
        },
        semanticLabel: 'Pilih kurir ${kurir.nama}',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: terpilih ? AppColors.primary.withValues(alpha: 0.06) : AppColors.surface,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: terpilih ? AppColors.primary : AppColors.divider,
              width: terpilih ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s4),
                child: _RadioDot(terpilih: terpilih),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            kurir.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title,
                          ),
                        ),
                        if (kurir.id == widget.daftarKurir.first.id)
                          Container(
                            margin: const EdgeInsets.only(left: AppSpace.s8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s8,
                              vertical: 2,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              'EKSKLUSIF',
                              style: AppText.label.copyWith(
                                color: AppColors.onPrimary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      kurir.wilayah.isNotEmpty
                          ? kurir.wilayah
                          : 'Layanan prioritas ME',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      'Tiba ${kurir.tarif == 0 ? 'besok' : '2–3 hari kerja'}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    estimasi,
                    style: AppText.title.copyWith(fontSize: 15),
                  ),
                  if (kurir.tarif > 0)
                    Text(
                      'Rp 0',
                      style: AppText.caption.copyWith(
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Section: layanan gift opsional
  Widget _bangunLayananGift(bool masuk) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      child: FadeSlideIn(
        aktif: masuk,
        delay: MotionDur.staggerJudul * 3,
        dari: const Offset(0, 20),
        child: SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.card_giftcard_outlined,
                    size: 20,
                    color: AppColors.onSurface,
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Text('Kemas sebagai hadiah', style: AppText.title),
                  ),
                  Switch(
                    value: _kemasHadiah,
                    onChanged: (value) {
                      _tampilan.perbarui(() {
                        _kemasHadiah = value;
                      });
                    },
                    activeThumbColor: AppColors.onPrimary,
                    activeTrackColor: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              Text(
                'Kotak pita sutra hitam ME Signature dan kertas tisu atelier (bebas biaya)',
                style: AppText.caption,
              ),
              if (_kemasHadiah) ...[
                const SizedBox(height: AppSpace.s12),
                TextField(
                  controller: _kartuUcapanController,
                  maxLines: 2,
                  style: AppText.body.copyWith(color: AppColors.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Tuliskan pesan kartu ucapan khusus (opsional)…',
                    hintStyle: AppText.caption,
                    filled: true,
                    fillColor: AppColors.surfaceMuted,
                    contentPadding: const EdgeInsets.all(AppSpace.s12),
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
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _bangunPanelBawah() {
    final siap = _keadaanEstimasi == KeadaanMuat.berhasil &&
        _estimasiCheckout != null;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpace.s16),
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
                  Text('Total tagihan', style: AppText.label),
                  const SizedBox(height: AppSpace.s4),
                  if (_keadaanEstimasi == KeadaanMuat.memuat)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (siap)
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatRupiah(_estimasiCheckout!.total),
                          style: AppText.priceSmall.copyWith(fontSize: 20),
                        ),
                        if (_estimasiCheckout!.ongkir == 0) ...[
                          const SizedBox(width: AppSpace.s8),
                          Text(
                            'BEBAS ONGKIR',
                            style: AppText.label.copyWith(
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ],
                    ),
                    )
                  else if (_keadaanEstimasi == KeadaanMuat.kosong)
                    Text('Pilih kurir untuk estimasi.', style: AppText.caption)
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 200),
                          child: Text(
                            _pesanTampilanGalatEstimasi,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(color: AppColors.danger),
                          ),
                        ),
                        GestureDetector(
                          onTap: _muatEstimasiCheckout,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                            child: Text(
                              'Coba hitung ulang',
                              style: AppText.caption.copyWith(
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Estimasi tiba', style: AppText.label),
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    _kurirTerpilih?.tarif == 0
                        ? 'Besok sore'
                        : '2–3 hari kerja',
                    style: AppText.body.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s12),
          PrimaryPillButton(
            label: 'Lanjut ke pembayaran',
            ikonAkhir: Icons.arrow_forward_rounded,
            onPressed: siap ? _lanjutKePembayaran : null,
          ),
        ],
      ),
    );
  }
}

/// Radio dot lingkaran 20px untuk pilihan alamat/kurir.
class _RadioDot extends StatelessWidget {
  final bool terpilih;

  const _RadioDot({required this.terpilih});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: terpilih ? AppColors.primary : Colors.transparent,
        border: Border.all(
          color: terpilih ? AppColors.primary : AppColors.onSurfaceMuted,
          width: 2,
        ),
      ),
      child: terpilih
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.onPrimary)
          : null,
    );
  }
}

/// Teks aksi kecil dengan underline untuk aksi sekunder.
class PressableText extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const PressableText({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s8,
        ),
        child: Text(
          label,
          style: AppText.title.copyWith(
            fontSize: 13,
            color: AppColors.onSurface,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
  }
}
