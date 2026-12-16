import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/alamat.dart';
import '../motion/fade_slide_in.dart';
import '../motion/motion_tokens.dart';
import '../motion/pressable_scale.dart';
import '../services/layanan_api.dart';
import '../services/layanan_lokasi.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_alamat.dart';
import '../services/state_pengguna.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/pill_buttons.dart';
import '../widgets/soft_card.dart';
import '../widgets/peta_leaflet_widget.dart';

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
  bool _animasiMasuk = true;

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
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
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
      AppToast.tampilkan(
        context,
        pesan: hasilGps.pesanGalat ?? 'Gagal mendapatkan lokasi GPS.',
        ikon: Icons.error_outline_rounded,
        warnaIkon: AppColors.danger,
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
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.panel)),
      ),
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
    AppToast.tampilkan(
      context,
      pesan: hasil.galat ?? 'Gagal menyimpan alamat.',
      ikon: Icons.error_outline_rounded,
      warnaIkon: AppColors.danger,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        final masuk = _animasiMasuk;
        return AppScaffold(
          header: HeaderNavigasi(
            judul: widget.alamatAwal == null
                ? 'Tambah alamat'
                : 'Ubah alamat',
            onKembali: () => Navigator.maybePop(context),
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Peta & GPS
                FadeSlideIn(
                  aktif: masuk,
                  dari: const Offset(0, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pin lokasi', style: AppText.title),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        'Ketuk peta atau gunakan GPS untuk menandai titik kirim.',
                        style: AppText.caption,
                      ),
                      const SizedBox(height: AppSpace.s12),
                      ClipRRect(
                        borderRadius: AppRadius.cardAll,
                        child: PetaLeafletWidget(
                          latitudeAwal: _latitude,
                          longitudeAwal: _longitude,
                          tinggi: 220,
                          pengendali: _pengendaliPeta,
                          sedangMemuatGps: _sedangMemuatGps,
                          onKlikGps: _gunakanLokasiSaatIni,
                          onLokasiDipilih: _prosesKoordinatDipilih,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s12),
                      SoftCard(
                        padding: EdgeInsets.zero,
                        onTap: _sedangMemuatGps ? null : _gunakanLokasiSaatIni,
                        semanticLabel: 'Gunakan lokasi GPS saat ini',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s16,
                            vertical: AppSpace.s14,
                          ),
                          child: Row(
                            children: [
                              if (_sedangMemuatGps || _sedangReverseGeocode)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.onSurface,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.my_location_rounded,
                                  size: 20,
                                  color: AppColors.onSurface,
                                ),
                              const SizedBox(width: AppSpace.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Gunakan lokasi GPS saat ini',
                                      style: AppText.title.copyWith(fontSize: 14),
                                    ),
                                    if (_statusPeta != null) ...[
                                      const SizedBox(height: AppSpace.s2),
                                      Text(_statusPeta!, style: AppText.caption),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: AppColors.onSurfaceMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s24),

                // Label alamat
                FadeSlideIn(
                  aktif: masuk,
                  delay: MotionDur.staggerJudul,
                  dari: const Offset(0, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Label alamat', style: AppText.title),
                      const SizedBox(height: AppSpace.s12),
                      Row(
                        children: ['Rumah', 'Apartemen', 'Kantor', 'Lainnya']
                            .map((label) {
                          final selected = _labelAlamat == label;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: label == 'Lainnya'
                                    ? 0
                                    : AppSpace.s8,
                              ),
                              child: PressableScale(
                                jenis: JenisTekan.chip,
                                onTap: () => _tampilan.perbarui(
                                  () => _labelAlamat = label,
                                ),
                                semanticLabel: label,
                                child: AnimatedContainer(
                                  duration: MotionDur.quick,
                                  height: AppSize.chip,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.surfaceMuted,
                                        borderRadius: AppRadius.pillAll,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.title.copyWith(
                                      fontSize: 12,
                                      color: selected
                                          ? AppColors.onPrimary
                                          : AppColors.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s24),

                // Form fields
                FadeSlideIn(
                  aktif: masuk,
                  delay: MotionDur.staggerJudul * 2,
                  dari: const Offset(0, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildField(
                        label: 'Nama lengkap penerima',
                        controller: _namaController,
                        validator: _wajib,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Nomor telepon',
                        controller: _teleponController,
                        prefix: const Padding(
                          padding: EdgeInsets.only(right: AppSpace.s8),
                          child: Text('+62'),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: _wajib,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Kota, kecamatan & kode pos',
                        controller: _kotaController,
                        readOnly: true,
                        onTap: _bukaPemilihKotaRajaOngkir,
                        suffixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppColors.onSurfaceMuted,
                        ),
                        validator: _wajib,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Alamat lengkap / jalan',
                        controller: _alamatController,
                        maxLines: 3,
                        validator: _wajib,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Patokan / catatan kurir (opsional)',
                        controller: _catatanController,
                      ),
                      const SizedBox(height: AppSpace.s16),

                      // Opsi toggle dalam SoftCard
                      SoftCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _barisToggle(
                              ikon: Icons.star_outline_rounded,
                              judul: 'Jadikan alamat utama',
                              deskripsi:
                                  'Gunakan sebagai tujuan pengiriman baku untuk pesanan berikutnya.',
                              nilai: _jadikanUtama,
                              onChanged: (v) => _tampilan.perbarui(
                                () => _jadikanUtama = v,
                              ),
                            ),
                            if (widget.tampilkanOpsiSimpan)
                              Container(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: AppColors.divider,
                                      width: 0.5,
                                    ),
                                  ),
                                ),
                                child: _barisToggle(
                                  ikon: Icons.bookmark_outline_rounded,
                                  judul: 'Simpan ke buku alamat',
                                  deskripsi:
                                      'Sinkronkan ke profil akunmu untuk dipakai lagi.',
                                  nilai: _simpanKeBukuAlamat,
                                  onChanged: (v) => _tampilan.perbarui(
                                    () => _simpanKeBukuAlamat = v,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s24),
              ],
            ),
          ),
          bottomPanel: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryPillButton(
                label: _sedangMenyimpan
                    ? 'Menyimpan…'
                    : widget.alamatAwal == null
                        ? 'Simpan alamat'
                        : 'Perbarui alamat',
                loading: _sedangMenyimpan,
                onPressed: _simpan,
              ),
              const SizedBox(height: AppSpace.s8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: Text('Batal', style: AppText.caption.copyWith(
                    color: AppColors.onSurfaceMuted,
                    fontWeight: FontWeight.w600,
                  )),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _barisToggle({
    required IconData ikon,
    required String judul,
    required String deskripsi,
    required bool nilai,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s14,
      ),
      child: Row(
        children: [
          Icon(ikon, size: 20, color: AppColors.onSurface),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: AppText.title.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(deskripsi, style: AppText.caption),
              ],
            ),
          ),
          Switch.adaptive(
            value: nilai,
            activeTrackColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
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
        Text(label, style: AppText.label.copyWith(color: AppColors.onSurface)),
        const SizedBox(height: AppSpace.s8),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          style: AppText.body.copyWith(color: AppColors.onSurface),
          decoration: InputDecoration(
            prefix: prefix,
            suffixIcon: suffixIcon,
            hintStyle: AppText.caption,
            filled: true,
            fillColor: AppColors.surfaceMuted,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s16,
              vertical: AppSpace.s14,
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
              borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppRadius.cardAll,
              borderSide: const BorderSide(color: AppColors.danger),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: AppRadius.cardAll,
              borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
          ),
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
              left: AppSpace.s20,
              right: AppSpace.s20,
              top: AppSpace.s20,
              bottom: MediaQuery.of(context).viewInsets.bottom + AppSpace.s20,
            ),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: AppSpace.s16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: AppRadius.pillAll,
                      ),
                    ),
                  ),
                  Text(
                    'Pilih kota / kecamatan',
                    style: AppText.h2.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    'Data wilayah dari RajaOngkir untuk perhitungan ongkir.',
                    style: AppText.caption,
                  ),
                  const SizedBox(height: AppSpace.s16),
                  TextField(
                    controller: _cariController,
                    autofocus: true,
                    style: AppText.body.copyWith(color: AppColors.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Ketik nama kecamatan, kota, atau kode pos…',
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
                        vertical: AppSpace.s14,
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
                      _debounce?.cancel();
                      _debounce = Timer(const Duration(milliseconds: 450), () {
                        _cariKota(val);
                      });
                    },
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Expanded(
                    child: _memuat
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.onSurface,
                              strokeWidth: 2.5,
                            ),
                          )
                        : _galat != null
                            ? Center(
                                child: Text(
                                  _galat!,
                                  style: AppText.body.copyWith(
                                    color: AppColors.danger,
                                  ),
                                ),
                              )
                            : _hasil.isEmpty
                                ? Center(
                                    child: Text(
                                      'Wilayah tidak ditemukan. Coba kata kunci lain.',
                                      style: AppText.caption,
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: _hasil.length,
                                    separatorBuilder: (_, _) => const Divider(
                                      height: 1,
                                      color: AppColors.divider,
                                    ),
                                    itemBuilder: (context, index) {
                                      final item = _hasil[index];
                                      return ListTile(
                                        contentPadding: const EdgeInsets.symmetric(
                                          vertical: AppSpace.s4,
                                        ),
                                        title: Text(
                                          item.label.isNotEmpty
                                              ? item.label
                                              : item.namaKota,
                                          style: AppText.title.copyWith(
                                            fontSize: 14,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'ID RajaOngkir: ${item.id}',
                                          style: AppText.caption,
                                        ),
                                        trailing: const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 20,
                                          color: AppColors.onSurfaceMuted,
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
