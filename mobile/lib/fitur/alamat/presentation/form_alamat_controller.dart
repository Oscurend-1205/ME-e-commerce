import 'package:flutter/widgets.dart';

import '../../../core/hasil.dart';
import '../../../models/alamat.dart';
import '../../../models/lokasi.dart';
import '../domain/aturan_alamat.dart';
import '../domain/lokasi_repository.dart';
import '../domain/usecases/simpan_alamat.dart';
import '../domain/usecases/tentukan_wilayah_titik.dart';

/// Status layar form tambah/ubah alamat (tanpa setState, tanpa akses API langsung).
class FormAlamatController extends ChangeNotifier {
  final SimpanAlamat _simpan;
  final TentukanWilayahTitik _wilayah;
  final LokasiRepository _lokasi;
  final Alamat? alamatAwal;
  final bool _sudahLogin;
  final bool tampilkanOpsiSimpan;

  /// Diisi halaman untuk menggeser pin peta.
  void Function(double lat, double lng)? pindahkanPeta;

  FormAlamatController({
    required SimpanAlamat simpan,
    required TentukanWilayahTitik wilayah,
    required LokasiRepository lokasi,
    required int jumlahAlamatAda,
    required bool sudahLogin,
    this.alamatAwal,
    this.tampilkanOpsiSimpan = false,
    String namaProfil = '',
    String teleponProfil = '',
  }) : _simpan = simpan,
       _wilayah = wilayah,
       _lokasi = lokasi,
       _sudahLogin = sudahLogin {
    final a = alamatAwal;
    if (a != null) {
      nama.text = a.nama;
      telepon.text = AturanAlamat.tanpaKodeNegara(a.telepon);
      alamat.text = a.alamat;
      catatan.text = a.catatan;
      label = a.label;
      jadikanUtama = a.utama;
      kotaId = a.kotaId;
      kotaNama = a.kotaNama;
      desa = a.desa;
      kecamatan = a.kecamatan;
      provinsiNama = a.provinsiNama;
      kodePos = a.kodePos;
      if (a.latitude != null && a.longitude != null) {
        latitude = a.latitude!;
        longitude = a.longitude!;
      }
      kota.text = AturanAlamat.labelKota(a);
      _segarkanWilayah();
    } else {
      // Penerima bawaan = pemilik akun (profil); tetap bisa diubah.
      final n = namaProfil.trim();
      if (sudahLogin && n.isNotEmpty) nama.text = n;
      telepon.text = AturanAlamat.tanpaKodeNegara(teleponProfil);
      label = AturanAlamat.labelBawaan(jumlahAlamatAda);
      jadikanUtama = AturanAlamat.utamaBawaan(jumlahAlamatAda);
    }
  }

  final nama = TextEditingController();
  final telepon = TextEditingController();
  final kota = TextEditingController();
  final alamat = TextEditingController();
  final catatan = TextEditingController();

  // Kolom wilayah (hanya-baca): terisi otomatis dari peta/GPS atau pemilih RajaOngkir.
  final desaTeks = TextEditingController();
  final kecamatanTeks = TextEditingController();
  final kabupatenTeks = TextEditingController();
  final provinsiTeks = TextEditingController();
  final idRajaOngkirTeks = TextEditingController();

  String label = 'Rumah';
  bool jadikanUtama = true;
  bool simpanKeBukuAlamat = true;

  // Koordinat default: Jakarta Pusat.
  double latitude = -6.1937;
  double longitude = 106.8230;
  String? kotaId;
  String? kotaNama;
  String? desa;
  String? kecamatan;
  String? provinsiNama;
  String? kodePos;

  bool sedangMemuatGps = false;
  bool sedangReverseGeocode = false;
  bool sedangMenyimpan = false;
  String? statusPeta;

  bool _dibuang = false;

  void _segarkanWilayah() {
    desaTeks.text = desa ?? '';
    kecamatanTeks.text = kecamatan ?? '';
    kabupatenTeks.text = kotaNama ?? '';
    provinsiTeks.text = provinsiNama ?? '';
    idRajaOngkirTeks.text = kotaId ?? '';
  }

  void _kabari() {
    if (!_dibuang) notifyListeners();
  }

  void pilihLabel(String l) {
    label = l;
    _kabari();
  }

  void ubahJadikanUtama(bool v) {
    jadikanUtama = v;
    _kabari();
  }

  void ubahSimpanKeBuku(bool v) {
    simpanKeBukuAlamat = v;
    _kabari();
  }

  /// Mengambil posisi GPS lalu menerjemahkannya ke wilayah.
  /// Mengembalikan pesan galat untuk ditampilkan (null bila sukses/diabaikan).
  Future<String?> gunakanLokasiSaatIni() async {
    if (sedangMemuatGps) return null;
    sedangMemuatGps = true;
    statusPeta = 'Meminta izin & mengambil posisi GPS...';
    _kabari();

    final gps = await _lokasi.lokasiSaatIni();
    if (_dibuang) return null;

    final lat = gps.latitude;
    final lng = gps.longitude;
    if (!gps.berhasil || lat == null || lng == null) {
      sedangMemuatGps = false;
      statusPeta = gps.pesanGalat;
      _kabari();
      return gps.pesanGalat ?? 'Gagal mendapatkan lokasi GPS.';
    }

    latitude = lat;
    longitude = lng;
    sedangMemuatGps = false;
    _kabari();

    pindahkanPeta?.call(lat, lng);
    await prosesKoordinat(lat, lng);
    return null;
  }

  Future<void> prosesKoordinat(double lat, double lng) async {
    latitude = lat;
    longitude = lng;
    sedangReverseGeocode = true;
    statusPeta = 'Mencocokkan titik peta dengan wilayah RajaOngkir...';
    _kabari();

    final w = await _wilayah(lat, lng);
    if (_dibuang) return;

    switch (w) {
      case WilayahCocok(:final geo, :final destinasi, :final sekitar):
        if (geo.alamatJalan.isNotEmpty) alamat.text = geo.alamatJalan;
        _terapkanDestinasi(destinasi);
        statusPeta = sekitar
            ? 'Desa/kecamatan persis tidak ada di RajaOngkir, dipilih terdekat: ${destinasi.kecamatan}, ${destinasi.namaKota}. Periksa & ubah bila kurang tepat.'
            : 'Lokasi cocok dengan RajaOngkir: ${destinasi.label} (ID ${destinasi.id})';
      case WilayahTerdeteksi(:final geo):
        if (geo.alamatJalan.isNotEmpty) alamat.text = geo.alamatJalan;
        kotaId = null;
        kotaNama = geo.kota;
        desa = geo.kelurahan;
        kecamatan = geo.kecamatan;
        provinsiNama = geo.provinsi;
        kodePos = geo.kodePos;
        kota.text = geo.labelKotaLengkap;
        _segarkanWilayah();
        statusPeta =
            'Alamat terdeteksi (${geo.kecamatan}, ${geo.kota}, ${geo.provinsi}) tetapi belum ada di RajaOngkir. Ketuk kolom kota untuk memilih manual.';
      case WilayahTakDikenal():
        statusPeta =
            'Titik dipilih (${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}).';
    }
    sedangReverseGeocode = false;
    _kabari();
  }

  void _terapkanDestinasi(DestinasiRajaOngkir d) {
    kotaId = d.id;
    kotaNama = d.namaKota;
    desa = d.kelurahan;
    kecamatan = d.kecamatan;
    provinsiNama = d.provinsi;
    kodePos = d.kodePos;
    kota.text = d.label;
    _segarkanWilayah();
  }

  /// Destinasi dipilih manual lewat sheet; pin peta ikut digeser ke wilayahnya.
  Future<void> pilihDestinasi(DestinasiRajaOngkir d) async {
    _terapkanDestinasi(d);
    statusPeta = 'Destinasi RajaOngkir dipilih: ${d.namaKota} (ID ${d.id})';
    _kabari();

    final kueri = [
      if (d.kelurahan.isNotEmpty) d.kelurahan,
      if (d.kecamatan.isNotEmpty) d.kecamatan,
      if (d.namaKota.isNotEmpty) d.namaKota,
      if (d.provinsi.isNotEmpty) d.provinsi,
    ].join(', ');
    final koor = await _lokasi.geocodeAlamat(
      kueri.isNotEmpty ? kueri : d.label,
    );
    if (koor != null && !_dibuang) {
      latitude = koor.lat;
      longitude = koor.lng;
      _kabari();
      pindahkanPeta?.call(koor.lat, koor.lng);
    }
  }

  /// Membangun alamat dari isian form.
  Alamat bangunAlamat() => Alamat(
    id: alamatAwal?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
    serverId: alamatAwal?.serverId,
    nama: nama.text.trim(),
    telepon: AturanAlamat.teleponLengkap(telepon.text),
    alamat: AturanAlamat.alamatLengkap(alamat.text, kota.text),
    label: label,
    catatan: catatan.text.trim(),
    utama: jadikanUtama,
    kotaId: kotaId,
    kotaNama: kotaNama,
    desa: desa,
    kecamatan: kecamatan,
    provinsiNama: provinsiNama,
    kodePos: kodePos,
    latitude: latitude,
    longitude: longitude,
  );

  /// Null bila sedang menyimpan. Form harus sudah divalidasi halaman.
  Future<Hasil<Alamat>?> simpan() async {
    if (sedangMenyimpan) return null;
    final simpanKeAkun =
        _sudahLogin && (!tampilkanOpsiSimpan || simpanKeBukuAlamat);

    sedangMenyimpan = true;
    _kabari();
    final hasil = await _simpan(bangunAlamat(), simpanKeAkun: simpanKeAkun);
    sedangMenyimpan = false;
    _kabari();
    return hasil;
  }

  @override
  void dispose() {
    _dibuang = true;
    nama.dispose();
    telepon.dispose();
    kota.dispose();
    alamat.dispose();
    catatan.dispose();
    desaTeks.dispose();
    kecamatanTeks.dispose();
    kabupatenTeks.dispose();
    provinsiTeks.dispose();
    idRajaOngkirTeks.dispose();
    super.dispose();
  }
}
