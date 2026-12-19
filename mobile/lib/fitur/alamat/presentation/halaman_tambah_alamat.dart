import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../models/alamat.dart';
import '../../../models/lokasi.dart';
import '../../../motion/fade_slide_in.dart';
import '../../../motion/motion_tokens.dart';
import '../../../motion/pressable_scale.dart';
import '../../../services/state_pengguna.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../../../widgets/peta_leaflet_widget.dart';
import '../data/alamat_repository_impl.dart';
import '../domain/alamat_repository.dart';
import '../domain/lokasi_repository.dart';
import '../domain/usecases/cari_destinasi.dart';
import '../domain/usecases/simpan_alamat.dart';
import '../domain/usecases/tentukan_wilayah_titik.dart';
import 'form_alamat_controller.dart';
import 'pemilih_destinasi_controller.dart';

/// Form tambah/ubah alamat. Secara bawaan alamat langsung disimpan ke buku
/// alamat akun (server) dan halaman mengembalikan alamat yang tersimpan.
class HalamanTambahAlamat extends StatefulWidget {
  final Alamat? alamatAwal;

  /// Tampilkan pilihan "Simpan ke Buku Alamat" (dipakai dari Checkout, agar
  /// pengguna bisa memakai alamat sekali kirim tanpa menyimpannya).
  final bool tampilkanOpsiSimpan;

  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final AlamatRepository repositori;
  final LokasiRepository lokasi;

  const HalamanTambahAlamat({
    super.key,
    this.alamatAwal,
    this.tampilkanOpsiSimpan = false,
    this.repositori = const AlamatRepositoryImpl(),
    this.lokasi = const LokasiRepositoryImpl(),
  });

  @override
  State<HalamanTambahAlamat> createState() => _HalamanTambahAlamatState();
}

class _HalamanTambahAlamatState extends State<HalamanTambahAlamat> {
  late final FormAlamatController _c = FormAlamatController(
    simpan: SimpanAlamat(widget.repositori),
    wilayah: TentukanWilayahTitik(widget.lokasi),
    lokasi: widget.lokasi,
    jumlahAlamatAda: widget.repositori.daftar.value.length,
    sudahLogin: StatePengguna.isLoggedInNotifier.value,
    alamatAwal: widget.alamatAwal,
    tampilkanOpsiSimpan: widget.tampilkanOpsiSimpan,
    namaProfil: StatePengguna.namaUserNotifier.value,
    teleponProfil: StatePengguna.noTelpNotifier.value ?? '',
  );
  final _formKey = GlobalKey<FormState>();
  final PengendaliPetaLeaflet _pengendaliPeta = PengendaliPetaLeaflet();
  bool _animasiMasuk = true;

  @override
  void initState() {
    super.initState();
    _c.pindahkanPeta = _pengendaliPeta.pindahkanKe;
    Future.delayed(MotionDur.reveal, () {
      if (mounted) _animasiMasuk = false;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String? _wajib(String? nilai) =>
      (nilai == null || nilai.trim().isEmpty) ? 'Kolom ini wajib diisi.' : null;

  void _toastGalat(String pesan) => AppToast.tampilkan(
    context,
    pesan: pesan,
    ikon: Icons.error_outline_rounded,
    warnaIkon: AppColors.danger,
  );

  Future<void> _gunakanLokasiSaatIni() async {
    final galat = await _c.gunakanLokasiSaatIni();
    if (galat != null && mounted) _toastGalat(galat);
  }

  Future<void> _prosesKoordinatDipilih(double lat, double lng) =>
      _c.prosesKoordinat(lat, lng);

  Future<void> _bukaPemilihKotaRajaOngkir() async {
    final dipilih = await showModalBottomSheet<DestinasiRajaOngkir>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.panel),
        ),
      ),
      builder: (ctx) => _PemilihDestinasiRajaOngkir(
        kataAwal: _c.kotaNama ?? '',
        lokasi: widget.lokasi,
      ),
    );

    if (dipilih == null || !mounted) return;
    await _c.pilihDestinasi(dipilih);
  }

  Future<void> _simpan() async {
    if (_c.sedangMenyimpan) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final hasil = await _c.simpan();
    if (!mounted || hasil == null) return;

    switch (hasil) {
      case Sukses(:final data):
        Navigator.pop(context, data);
      case Gagal(:final pesan):
        _toastGalat(pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final masuk = _animasiMasuk;
        return AppScaffold(
          header: HeaderNavigasi(
            judul: widget.alamatAwal == null ? 'Tambah alamat' : 'Ubah alamat',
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
                          latitudeAwal: _c.latitude,
                          longitudeAwal: _c.longitude,
                          tinggi: 220,
                          pengendali: _pengendaliPeta,
                          sedangMemuatGps: _c.sedangMemuatGps,
                          onKlikGps: _gunakanLokasiSaatIni,
                          onLokasiDipilih: _prosesKoordinatDipilih,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s12),
                      SoftCard(
                        padding: EdgeInsets.zero,
                        onTap: _c.sedangMemuatGps
                            ? null
                            : _gunakanLokasiSaatIni,
                        semanticLabel: 'Gunakan lokasi GPS saat ini',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s16,
                            vertical: AppSpace.s14,
                          ),
                          child: Row(
                            children: [
                              if (_c.sedangMemuatGps || _c.sedangReverseGeocode)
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
                                      style: AppText.title.copyWith(
                                        fontSize: 14,
                                      ),
                                    ),
                                    if (_c.statusPeta != null) ...[
                                      const SizedBox(height: AppSpace.s2),
                                      Text(
                                        _c.statusPeta!,
                                        style: AppText.caption,
                                      ),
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
                              final selected = _c.label == label;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: label == 'Lainnya' ? 0 : AppSpace.s8,
                                  ),
                                  child: PressableScale(
                                    jenis: JenisTekan.chip,
                                    onTap: () => _c.pilihLabel(label),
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
                            })
                            .toList(),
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
                        controller: _c.nama,
                        validator: _wajib,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Nomor telepon',
                        controller: _c.telepon,
                        prefix: const Padding(
                          padding: EdgeInsets.only(right: AppSpace.s8),
                          child: Text('+62'),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: _wajib,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Cari wilayah (desa, kecamatan, kota, kode pos)',
                        controller: _c.kota,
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
                        label: 'Provinsi',
                        controller: _c.provinsiTeks,
                        readOnly: true,
                        onTap: _bukaPemilihKotaRajaOngkir,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Kabupaten / Kota',
                        controller: _c.kabupatenTeks,
                        readOnly: true,
                        onTap: _bukaPemilihKotaRajaOngkir,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Kecamatan',
                        controller: _c.kecamatanTeks,
                        readOnly: true,
                        onTap: _bukaPemilihKotaRajaOngkir,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Desa / Kelurahan',
                        controller: _c.desaTeks,
                        readOnly: true,
                        onTap: _bukaPemilihKotaRajaOngkir,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'ID RajaOngkir (otomatis)',
                        controller: _c.idRajaOngkirTeks,
                        readOnly: true,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Alamat lengkap / jalan',
                        controller: _c.alamat,
                        maxLines: 3,
                        validator: _wajib,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _buildField(
                        label: 'Patokan / catatan kurir (opsional)',
                        controller: _c.catatan,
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
                              nilai: _c.jadikanUtama,
                              onChanged: _c.ubahJadikanUtama,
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
                                  nilai: _c.simpanKeBukuAlamat,
                                  onChanged: _c.ubahSimpanKeBuku,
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
                label: _c.sedangMenyimpan
                    ? 'Menyimpan…'
                    : widget.alamatAwal == null
                    ? 'Simpan alamat'
                    : 'Perbarui alamat',
                loading: _c.sedangMenyimpan,
                onPressed: _simpan,
              ),
              const SizedBox(height: AppSpace.s8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: Text(
                    'Batal',
                    style: AppText.caption.copyWith(
                      color: AppColors.onSurfaceMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.2,
              ),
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
  final LokasiRepository lokasi;

  const _PemilihDestinasiRajaOngkir({
    required this.kataAwal,
    required this.lokasi,
  });

  @override
  State<_PemilihDestinasiRajaOngkir> createState() =>
      _PemilihDestinasiRajaOngkirState();
}

class _PemilihDestinasiRajaOngkirState
    extends State<_PemilihDestinasiRajaOngkir> {
  late final PemilihDestinasiController _c = PemilihDestinasiController(
    cari: CariDestinasi(widget.lokasi),
    kataAwal: widget.kataAwal,
  );

  @override
  void initState() {
    super.initState();
    _c.mulai();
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
                    controller: _c.kata,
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
                    onChanged: _c.saatKetik,
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Expanded(
                    child: _c.memuat
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.onSurface,
                              strokeWidth: 2.5,
                            ),
                          )
                        : _c.galat != null
                        ? Center(
                            child: Text(
                              _c.galat!,
                              style: AppText.body.copyWith(
                                color: AppColors.danger,
                              ),
                            ),
                          )
                        : _c.hasil.isEmpty
                        ? Center(
                            child: Text(
                              'Wilayah tidak ditemukan. Coba kata kunci lain.',
                              style: AppText.caption,
                            ),
                          )
                        : ListView.separated(
                            itemCount: _c.hasil.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              color: AppColors.divider,
                            ),
                            itemBuilder: (context, index) {
                              final item = _c.hasil[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: AppSpace.s4,
                                ),
                                title: Text(
                                  item.label.isNotEmpty
                                      ? item.label
                                      : item.namaKota,
                                  style: AppText.title.copyWith(fontSize: 14),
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
