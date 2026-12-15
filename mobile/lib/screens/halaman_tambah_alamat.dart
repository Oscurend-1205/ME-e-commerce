import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/alamat.dart';
import '../services/layanan_api.dart';
import '../services/layanan_lokasi.dart';
import '../services/state_alamat.dart';
import '../services/state_pengguna.dart';
import '../theme.dart';
import '../widgets/peta_leaflet_widget.dart';
import '../services/pengendali_tampilan.dart';

/// Form tambah/ubah alamat. Secara bawaan alamat langsung disimpan ke buku
/// alamat akun (server) dan halaman mengembalikan alamat yang tersimpan.
class HalamanTambahAlamat extends StatefulWidget {
  final Alamat? alamatAwal;

  /// Tampilkan pilihan "Simpan ke Buku Alamat" (dipakai dari Checkout, agar
  /// pengguna bisa memakai alamat sekali kirim tanpa menyimpannya).
  final bool tampilkanOpsiSimpan;

  const HalamanTambahAlamat({
    super.key,
    this.alamatAwal,
    this.tampilkanOpsiSimpan = false,
  });

  @override
  State<HalamanTambahAlamat> createState() => _HalamanTambahAlamatState();
}

class _HalamanTambahAlamatState extends State<HalamanTambahAlamat> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _teleponController = TextEditingController();
  final TextEditingController _kotaController = TextEditingController();
  final TextEditingController _alamatController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();
  final PengendaliPetaLeaflet _pengendaliPeta = PengendaliPetaLeaflet();

  String _labelAlamat = 'Rumah';
  bool _jadikanUtama = true;
  bool _simpanKeBukuAlamat = true;

  // Koordinat default: Jakarta Pusat (-6.1937, 106.8230)
  double _latitude = -6.1937;
  double _longitude = 106.8230;
  String? _kotaId;
  String? _kotaNama;
  String? _provinsiNama;
  String? _kodePos;

  bool _sedangMemuatGps = false;
  bool _sedangReverseGeocode = false;
  bool _sedangMenyimpan = false;
  String? _statusPeta;

  @override
  void initState() {
    super.initState();
    final alamatAwal = widget.alamatAwal;
    if (alamatAwal != null) {
      _namaController.text = alamatAwal.nama;
      _teleponController.text = _tanpaKodeNegara(alamatAwal.telepon);
      _alamatController.text = alamatAwal.alamat;
      _catatanController.text = alamatAwal.catatan;
      _labelAlamat = alamatAwal.label;
      _jadikanUtama = alamatAwal.utama;
      _simpanKeBukuAlamat = true;
      _kotaId = alamatAwal.kotaId;
      _kotaNama = alamatAwal.kotaNama;
      _provinsiNama = alamatAwal.provinsiNama;
      _kodePos = alamatAwal.kodePos;
      if (alamatAwal.latitude != null && alamatAwal.longitude != null) {
        _latitude = alamatAwal.latitude!;
        _longitude = alamatAwal.longitude!;
      }
      if (alamatAwal.kotaNama != null && alamatAwal.kotaNama!.isNotEmpty) {
        _kotaController.text = [
          alamatAwal.kotaNama,
          if (alamatAwal.kodePos != null && alamatAwal.kodePos!.isNotEmpty)
            alamatAwal.kodePos,
        ].join(' - ');
      }
    } else {
      // Penerima bawaan = pemilik akun (profil); tetap bisa diubah.
      final nama = StatePengguna.namaUserNotifier.value.trim();
      if (StatePengguna.isLoggedInNotifier.value && nama.isNotEmpty) {
        _namaController.text = nama;
      }
      _teleponController.text =
          _tanpaKodeNegara(StatePengguna.noTelpNotifier.value ?? '');
      _labelAlamat = StateAlamat.daftar.isEmpty ? 'Rumah' : 'Lainnya';
      // Alamat pertama selalu menjadi alamat utama
      _jadikanUtama = StateAlamat.daftar.isEmpty;
      _simpanKeBukuAlamat = true;
    }
  }

  /// "+62 812..." / "62812..." / "0812..." -> "812..." (prefix +62 sudah tampil di form).
  static String _tanpaKodeNegara(String telepon) {
    var t = telepon.trim();
    if (t.startsWith('+62')) {
      t = t.substring(3);
    } else if (t.startsWith('62')) {
      t = t.substring(2);
    } else if (t.startsWith('0')) {
      t = t.substring(1);
    }
    return t.trim();
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _namaController.dispose();
    _teleponController.dispose();
    _kotaController.dispose();
    _alamatController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  String? _wajib(String? nilai) =>
      (nilai == null || nilai.trim().isEmpty) ? 'Kolom ini wajib diisi.' : null;

  Future<void> _gunakanLokasiSaatIni() async {
    if (_sedangMemuatGps) return;
    _tampilan.perbarui(() {
      _sedangMemuatGps = true;
      _statusPeta = 'Meminta izin & mengambil posisi GPS...';
    });

    final hasilGps = await LayananLokasi.ambilLokasiSaatIni();
    if (!mounted) return;

    if (!hasilGps.berhasil ||
        hasilGps.latitude == null ||
        hasilGps.longitude == null) {
      _tampilan.perbarui(() {
        _sedangMemuatGps = false;
        _statusPeta = hasilGps.pesanGalat;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasilGps.pesanGalat ?? 'Gagal mendapatkan lokasi GPS.',
          ),
          backgroundColor: TemaAplikasi.errorColor,
        ),
      );
      return;
    }

    final lat = hasilGps.latitude!;
    final lng = hasilGps.longitude!;
    _tampilan.perbarui(() {
      _latitude = lat;
      _longitude = lng;
      _sedangMemuatGps = false;
    });

    _pengendaliPeta.pindahkanKe(lat, lng);
    await _prosesKoordinatDipilih(lat, lng);
  }

  Future<void> _prosesKoordinatDipilih(double lat, double lng) async {
    _tampilan.perbarui(() {
      _latitude = lat;
      _longitude = lng;
      _sedangReverseGeocode = true;
      _statusPeta = 'Mencocokkan titik peta dengan wilayah RajaOngkir...';
    });

    final hasilGeo = await LayananLokasi.reverseGeocode(lat, lng);
    if (!mounted) return;

    if (hasilGeo != null) {
      if (hasilGeo.alamatJalan.isNotEmpty) {
        _alamatController.text = hasilGeo.alamatJalan;
      }

      final cocokan = await LayananLokasi.cocokanDestinasiRajaOngkir(
        kodePos: hasilGeo.kodePos,
        kelurahan: hasilGeo.kelurahan,
        kecamatan: hasilGeo.kecamatan,
        kota: hasilGeo.kota,
        provinsi: hasilGeo.provinsi,
      );

      if (!mounted) return;

      if (cocokan != null) {
        final destinasi = cocokan.destinasi;
        _tampilan.perbarui(() {
          _kotaId = destinasi.id;
          _kotaNama = destinasi.namaKota;
          _provinsiNama = destinasi.provinsi;
          _kodePos = destinasi.kodePos;
          _kotaController.text = destinasi.label;
          _sedangReverseGeocode = false;
          _statusPeta = cocokan.apakahSekitar
              ? 'Titik persis tidak tersedia, dipilih area sekitar RajaOngkir: ${destinasi.namaKota}'
              : 'Titik tersinkron dengan RajaOngkir: ${destinasi.namaKota} (ID ${destinasi.id})';
        });
      } else {
        _tampilan.perbarui(() {
          _kotaNama = hasilGeo.kota;
          _provinsiNama = hasilGeo.provinsi;
          _kodePos = hasilGeo.kodePos;
          if (hasilGeo.labelKotaLengkap.isNotEmpty) {
            _kotaController.text = hasilGeo.labelKotaLengkap;
          }
          _sedangReverseGeocode = false;
          _statusPeta =
              'Alamat terdeteksi. Pilih kota RajaOngkir manual jika ongkir belum muncul.';
        });
      }
    } else {
      _tampilan.perbarui(() {
        _sedangReverseGeocode = false;
        _statusPeta =
            'Titik dipilih (${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}).';
      });
    }
  }

  Future<void> _bukaPemilihKotaRajaOngkir() async {
    final dipilih = await showModalBottomSheet<DestinasiRajaOngkir>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TemaAplikasi.surfaceWhite,
      builder: (ctx) => _PemilihDestinasiRajaOngkir(
        kataAwal: _kotaNama ?? '',
      ),
    );

    if (dipilih == null || !mounted) return;
    _tampilan.perbarui(() {
      _kotaId = dipilih.id;
      _kotaNama = dipilih.namaKota;
      _provinsiNama = dipilih.provinsi;
      _kodePos = dipilih.kodePos;
      _kotaController.text = dipilih.label;
      _statusPeta =
          'Destinasi RajaOngkir dipilih: ${dipilih.namaKota} (ID ${dipilih.id})';
    });

    // Sinkronkan juga pin peta Leaflet ke wilayah yang dipilih manual
    final kueriPeta = [
      if (dipilih.kecamatan.isNotEmpty) dipilih.kecamatan,
      if (dipilih.namaKota.isNotEmpty) dipilih.namaKota,
    ].join(', ');
    final koor = await LayananLokasi.geocodeAlamat(
      kueriPeta.isNotEmpty ? kueriPeta : dipilih.label,
    );
    if (koor != null && mounted) {
      _tampilan.perbarui(() {
        _latitude = koor.lat;
        _longitude = koor.lng;
      });
      _pengendaliPeta.pindahkanKe(koor.lat, koor.lng);
    }
  }

  Future<void> _simpan() async {
    if (_sedangMenyimpan) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final jalanSaja = _alamatController.text.trim();
    final labelKota = _kotaController.text.trim();
    // Saat mengubah alamat lama, teks kota bisa sudah termasuk di kolom alamat.
    final alamatLengkap = (labelKota.isEmpty || jalanSaja.contains(labelKota))
        ? jalanSaja
        : '$jalanSaja, $labelKota';

    final alamat = Alamat(
      id: widget.alamatAwal?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      serverId: widget.alamatAwal?.serverId,
      nama: _namaController.text.trim(),
      telepon: '+62 ${_tanpaKodeNegara(_teleponController.text)}',
      alamat: alamatLengkap,
      label: _labelAlamat,
      catatan: _catatanController.text.trim(),
      utama: _jadikanUtama,
      kotaId: _kotaId,
      kotaNama: _kotaNama,
      provinsiNama: _provinsiNama,
      kodePos: _kodePos,
      latitude: _latitude,
      longitude: _longitude,
    );

    final simpanKeAkun = StatePengguna.isLoggedInNotifier.value &&
        (!widget.tampilkanOpsiSimpan || _simpanKeBukuAlamat);
    if (!simpanKeAkun) {
      // Alamat sekali pakai untuk checkout ini saja
      Navigator.pop(context, alamat);
      return;
    }

    _tampilan.perbarui(() => _sedangMenyimpan = true);
    final hasil = await StateAlamat.simpan(alamat);
    if (!mounted) return;
    _tampilan.perbarui(() => _sedangMenyimpan = false);

    if (hasil.alamat != null) {
      Navigator.pop(context, hasil.alamat);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hasil.galat ?? 'Gagal menyimpan alamat.'),
        backgroundColor: TemaAplikasi.errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
    return Scaffold(
      backgroundColor: TemaAplikasi.surfaceBright,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: TemaAplikasi.surfaceWhite,
        foregroundColor: TemaAplikasi.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          widget.alamatAwal == null ? 'TAMBAH ALAMAT BARU' : 'UBAH ALAMAT',
          style: const TextStyle(
            fontSize: 15,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w700,
            color: TemaAplikasi.primary,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PIN LOKASI PENGIRIMAN (LEAFLET & GPS)',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      PetaLeafletWidget(
                        latitudeAwal: _latitude,
                        longitudeAwal: _longitude,
                        tinggi: 220,
                        pengendali: _pengendaliPeta,
                        sedangMemuatGps: _sedangMemuatGps,
                        onKlikGps: _gunakanLokasiSaatIni,
                        onLokasiDipilih: _prosesKoordinatDipilih,
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: _sedangMemuatGps ? null : _gunakanLokasiSaatIni,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: TemaAplikasi.surfaceContainerLow,
                            border: Border.all(color: TemaAplikasi.borderGray),
                          ),
                          child: Row(
                            children: [
                              if (_sedangMemuatGps || _sedangReverseGeocode)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: TemaAplikasi.primary,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.near_me_rounded,
                                  size: 20,
                                  color: TemaAplikasi.primary,
                                ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Gunakan Lokasi GPS Saat Ini',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: TemaAplikasi.primary,
                                      ),
                                    ),
                                    if (_statusPeta != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        _statusPeta!,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: TemaAplikasi.secondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: TemaAplikasi.secondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'LABEL ALAMAT',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.secondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ['Rumah', 'Apartemen', 'Kantor', 'Lainnya']
                            .map((label) {
                              final selected = _labelAlamat == label;
                              return GestureDetector(
                                onTap: () =>
                                    _tampilan.perbarui(() => _labelAlamat = label),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? TemaAplikasi.primary
                                        : TemaAplikasi.surfaceContainerLow,
                                    border: Border.all(
                                      color: selected
                                          ? TemaAplikasi.primary
                                          : TemaAplikasi.borderGray,
                                    ),
                                  ),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? TemaAplikasi.onPrimary
                                          : TemaAplikasi.primary,
                                    ),
                                  ),
                                ),
                              );
                            })
                            .toList(),
                      ),
                      const SizedBox(height: 22),
                      _buildField(
                        label: 'NAMA LENGKAP PENERIMA',
                        controller: _namaController,
                        validator: _wajib,
                      ),
                      const SizedBox(height: 18),
                      _buildField(
                        label: 'NOMOR TELEPON',
                        controller: _teleponController,
                        prefix: const Text('+62 '),
                        keyboardType: TextInputType.phone,
                        validator: _wajib,
                      ),
                      const SizedBox(height: 18),
                      _buildField(
                        label: 'KOTA, KECAMATAN & KODE POS (RAJAONGKIR)',
                        controller: _kotaController,
                        readOnly: true,
                        onTap: _bukaPemilihKotaRajaOngkir,
                        suffixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: TemaAplikasi.secondary,
                        ),
                        validator: _wajib,
                      ),
                      const SizedBox(height: 18),
                      _buildField(
                        label: 'ALAMAT LENGKAP / JALAN',
                        controller: _alamatController,
                        maxLines: 3,
                        validator: _wajib,
                      ),
                      const SizedBox(height: 18),
                      _buildField(
                        label: 'PATOKAN / CATATAN COURIER (OPSIONAL)',
                        controller: _catatanController,
                      ),
                      const SizedBox(height: 22),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Jadikan Alamat Utama',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: TemaAplikasi.primary,
                          ),
                        ),
                        subtitle: const Text(
                          'Gunakan sebagai tujuan pengiriman baku untuk pesanan berikutnya',
                          style: TextStyle(
                            fontSize: 12,
                            color: TemaAplikasi.secondary,
                          ),
                        ),
                        value: _jadikanUtama,
                        activeTrackColor: TemaAplikasi.primary,
                        onChanged: (value) =>
                            _tampilan.perbarui(() => _jadikanUtama = value),
                      ),
                      if (widget.tampilkanOpsiSimpan) const SizedBox(height: 8),
                      if (widget.tampilkanOpsiSimpan)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Simpan ke Buku Alamat ME Privé',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: TemaAplikasi.primary,
                          ),
                        ),
                        subtitle: const Text(
                          'Sinkronkan ke profil eksklusif anggota Anda',
                          style: TextStyle(
                            fontSize: 12,
                            color: TemaAplikasi.secondary,
                          ),
                        ),
                        value: _simpanKeBukuAlamat,
                        activeTrackColor: TemaAplikasi.primary,
                        onChanged: (value) =>
                            _tampilan.perbarui(() => _simpanKeBukuAlamat = value),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              decoration: const BoxDecoration(
                color: TemaAplikasi.surfaceWhite,
                border: Border(
                  top: BorderSide(color: TemaAplikasi.borderGray, width: 1),
                ),
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _sedangMenyimpan ? null : _simpan,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: TemaAplikasi.primary,
                        foregroundColor: TemaAplikasi.onPrimary,
                      ),
                      child: Text(
                        _sedangMenyimpan
                            ? 'MENYIMPAN...'
                            : widget.alamatAwal == null
                                ? 'SIMPAN ALAMAT'
                                : 'PERBARUI ALAMAT',
                        style: const TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text(
                      'BATAL',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        color: TemaAplikasi.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  },
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    Widget? prefix,
    Widget? suffixIcon,
    bool readOnly = false,
    VoidCallback? onTap,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
            color: TemaAplikasi.secondary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            prefix: prefix,
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            filled: true,
            fillColor: TemaAplikasi.surfaceContainerLow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(
                color: TemaAplikasi.primary,
                width: 1.2,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
          ),
          style: const TextStyle(fontSize: 14, color: TemaAplikasi.primary),
        ),
      ],
    );
  }
}

class _PemilihDestinasiRajaOngkir extends StatefulWidget {
  final String kataAwal;

  const _PemilihDestinasiRajaOngkir({required this.kataAwal});

  @override
  State<_PemilihDestinasiRajaOngkir> createState() =>
      _PemilihDestinasiRajaOngkirState();
}

class _PemilihDestinasiRajaOngkirState
    extends State<_PemilihDestinasiRajaOngkir> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  final TextEditingController _cariController = TextEditingController();
  Timer? _debounce;
  List<DestinasiRajaOngkir> _hasil = [];
  bool _memuat = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _cariController.text =
        widget.kataAwal.isNotEmpty ? widget.kataAwal : 'Jakarta';
    _cariKota(_cariController.text);
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _debounce?.cancel();
    _cariController.dispose();
    super.dispose();
  }

  Future<void> _cariKota(String query) async {
    final q = query.trim();
    if (q.length < 2) return;

    _tampilan.perbarui(() {
      _memuat = true;
      _galat = null;
    });

    final res = await LayananApi.ambilKota(search: q);
    if (!mounted) return;

    if (res.berhasil && res.data is List) {
      final list = (res.data as List)
          .whereType<Map<String, dynamic>>()
          .map(DestinasiRajaOngkir.fromJson)
          .toList();
      _tampilan.perbarui(() {
        _hasil = list;
        _memuat = false;
      });
    } else {
      _tampilan.perbarui(() {
        _memuat = false;
        _galat = res.message.isNotEmpty
            ? res.message
            : 'Gagal memuat destinasi RajaOngkir.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PILIH KECAMATAN / KOTA (RAJAONGKIR)',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.primary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _cariController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Ketik nama kecamatan, kota, atau kode pos...',
                  prefixIcon: Icon(Icons.search_rounded),
                  border: OutlineInputBorder(),
                ),
                onChanged: (val) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 450), () {
                    _cariKota(val);
                  });
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _memuat
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: TemaAplikasi.primary,
                        ),
                      )
                    : _galat != null
                        ? Center(
                            child: Text(
                              _galat!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: TemaAplikasi.errorColor,
                              ),
                            ),
                          )
                        : _hasil.isEmpty
                            ? const Center(
                                child: Text(
                                  'Wilayah tidak ditemukan. Coba kata kunci lain.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: TemaAplikasi.secondary,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                itemCount: _hasil.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final item = _hasil[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      item.label.isNotEmpty
                                          ? item.label
                                          : item.namaKota,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: TemaAplikasi.primary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'ID RajaOngkir: ${item.id}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: TemaAplikasi.secondary,
                                      ),
                                    ),
                                    onTap: () => Navigator.pop(context, item),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  },
    );
  }
}
