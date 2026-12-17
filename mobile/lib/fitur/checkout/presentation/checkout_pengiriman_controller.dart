import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../enums.dart';
import '../../../models/alamat.dart';
import '../../../models/estimasi_checkout.dart';
import '../../../models/keranjang.dart';
import '../../../models/kurir.dart';
import '../domain/usecases/cek_ongkir_tujuan.dart';
import '../domain/usecases/hitung_estimasi_checkout.dart';

/// State layar alamat & kurir (langkah 2 checkout).
class CheckoutPengirimanController extends ChangeNotifier {
  final CekOngkirTujuan _cekOngkir;
  final HitungEstimasiCheckout _hitungEstimasi;

  final DataKeranjang dataKeranjang;
  final List<int> itemTerpilihIds;

  /// Kurir bawaan toko (dipakai bila tarif real-time tidak tersedia).
  final List<Kurir> kurirToko;

  /// Buku alamat akun dan alamat utamanya (diinjeksi dari state global).
  final List<Alamat> Function() bukuAlamat;
  final Alamat? Function() alamatUtama;

  CheckoutPengirimanController({
    required CekOngkirTujuan cekOngkir,
    required HitungEstimasiCheckout hitungEstimasi,
    required this.dataKeranjang,
    required this.itemTerpilihIds,
    required this.kurirToko,
    required this.bukuAlamat,
    required this.alamatUtama,
  }) : _cekOngkir = cekOngkir,
       _hitungEstimasi = hitungEstimasi;

  final List<Alamat> _alamatSekaliPakai = [];
  Alamat? alamatTerpilih;
  Kurir? kurirTerpilih;
  List<Kurir> _kurirOngkir = [];
  bool sedangMuatOngkir = false;
  String? pesanOngkir;

  EstimasiCheckout? estimasi;
  KeadaanMuat keadaanEstimasi = KeadaanMuat.memuat;
  JenisGalat jenisGalatEstimasi = JenisGalat.tidakDiketahui;
  String? pesanGalatEstimasi;
  int _nomorPermintaanEstimasi = 0;

  bool kemasHadiah = false;
  bool _sudahDispose = false;

  // -------------------------------------------------------------- turunan

  /// Buku alamat akun (server) + alamat sekali pakai.
  List<Alamat> get daftarAlamat => [...bukuAlamat(), ..._alamatSekaliPakai];

  /// true bila [alamat] hanya dipakai untuk checkout ini (tidak ada di buku alamat).
  bool alamatSekaliPakai(Alamat alamat) => _alamatSekaliPakai.contains(alamat);

  List<Kurir> get daftarKurirAktif =>
      _kurirOngkir.isNotEmpty ? _kurirOngkir : kurirToko;

  int get jumlahBarangTerpilih => dataKeranjang.items
      .where((i) => itemTerpilihIds.contains(i.id))
      .fold<int>(0, (s, i) => s + i.jumlah);

  String get pesanTampilanGalatEstimasi {
    switch (jenisGalatEstimasi) {
      case JenisGalat.tidakAdaSambungan:
        return 'Tidak dapat terhubung ke server. Periksa koneksi Anda.';
      case JenisGalat.batasWaktu:
        return 'Server tidak merespons. Silakan coba lagi.';
      case JenisGalat.validasi422:
      case JenisGalat.bentrok409:
        return pesanGalatEstimasi ?? 'Estimasi belum tersedia.';
      case JenisGalat.server500:
        return 'Terjadi kesalahan pada server. Silakan coba lagi.';
      case JenisGalat.tidakDiketahui:
        return 'Estimasi tidak dapat dimuat. Silakan coba lagi.';
    }
  }

  // ---------------------------------------------------------------- awal

  void mulai() {
    alamatTerpilih = alamatUtama();
    kurirTerpilih = kurirToko.isNotEmpty ? kurirToko.first : null;
    muatEstimasi();
    muatOngkir();
  }

  /// Dipanggil setelah buku alamat disegarkan dari server.
  void sinkronkanAlamat() {
    final dipilih = alamatTerpilih;
    final masihAda =
        dipilih != null && daftarAlamat.any((a) => a.id == dipilih.id);
    if (masihAda) return;
    final sebelumnya = dipilih?.kotaId;
    alamatTerpilih = alamatUtama();
    _beritahu();
    if (alamatTerpilih?.kotaId != sebelumnya) muatOngkir();
  }

  // ------------------------------------------------------------ pilihan

  void pilihAlamat(Alamat alamat) {
    alamatTerpilih = alamat;
    _beritahu();
    muatOngkir();
  }

  void pilihKurir(Kurir kurir) {
    kurirTerpilih = kurir;
    _beritahu();
    muatEstimasi();
  }

  void ubahKemasHadiah(bool nilai) {
    kemasHadiah = nilai;
    _beritahu();
  }

  /// Alamat baru dari form: yang tidak disimpan ke server dipakai sekali saja.
  void alamatDitambah(Alamat baru) {
    if (!baru.tersimpanDiServer) _alamatSekaliPakai.add(baru);
    alamatTerpilih = baru;
    _beritahu();
    muatOngkir();
  }

  void alamatDiubah(Alamat lama, Alamat hasil) {
    final i = _alamatSekaliPakai.indexWhere((a) => a.id == lama.id);
    if (i >= 0) {
      // Alamat sekali pakai yang diubah kini tersimpan di buku alamat.
      if (hasil.tersimpanDiServer) {
        _alamatSekaliPakai.removeAt(i);
      } else {
        _alamatSekaliPakai[i] = hasil;
      }
    }
    alamatTerpilih = hasil;
    _beritahu();
    muatOngkir();
  }

  // -------------------------------------------------------------- muat

  Future<void> muatOngkir() async {
    final alamat = alamatTerpilih;
    final kotaId = alamat?.kotaId;
    if (alamat == null || kotaId == null || kotaId.isEmpty) {
      _kurirOngkir = [];
      pesanOngkir = alamat == null
          ? null
          : 'Alamat belum memiliki kota tujuan. Ketuk Ubah pada alamat untuk memilih kota agar ongkir sesuai tujuan.';
      _beritahu();
      return;
    }

    sedangMuatOngkir = true;
    pesanOngkir = null;
    _beritahu();

    final hasil = await _cekOngkir(
      alamat: alamat,
      jumlahBarang: jumlahBarangTerpilih,
      fallbackKurirId: kurirToko.isNotEmpty ? kurirToko.first.id : 1,
    );

    switch (hasil) {
      case Sukses(data: final opsi):
        _kurirOngkir = opsi.kurir;
        kurirTerpilih = opsi.kurir.first;
        sedangMuatOngkir = false;
        final tujuan = alamat.kotaNama ?? 'Tujuan';
        pesanOngkir = opsi.estimasiJarak
            ? 'Estimasi ongkir berdasarkan jarak ke $tujuan (RajaOngkir sedang tidak tersedia)'
            : 'Tarif real-time RajaOngkir ($tujuan)';
        _beritahu();
        muatEstimasi();
      case Gagal():
        _kurirOngkir = [];
        sedangMuatOngkir = false;
        pesanOngkir = 'Menggunakan tarif kurir standar toko.';
        _beritahu();
    }
  }

  /// Hanya permintaan terbaru yang dipakai (hindari balapan respons).
  Future<void> muatEstimasi() async {
    final kurir = kurirTerpilih;
    if (kurir == null) {
      keadaanEstimasi = KeadaanMuat.kosong;
      estimasi = null;
      pesanGalatEstimasi = null;
      _beritahu();
      return;
    }

    final nomor = ++_nomorPermintaanEstimasi;
    keadaanEstimasi = KeadaanMuat.memuat;
    pesanGalatEstimasi = null;
    estimasi = null;
    _beritahu();

    final hasil = await _hitungEstimasi(
      kurir: kurir,
      itemIds: itemTerpilihIds,
      alamat: alamatTerpilih,
    );
    if (nomor != _nomorPermintaanEstimasi) return;

    switch (hasil) {
      case Sukses(:final data):
        estimasi = data;
        keadaanEstimasi = KeadaanMuat.berhasil;
      case Gagal(:final pesan, :final kode):
        jenisGalatEstimasi = tentukanJenisGalat(kode);
        pesanGalatEstimasi = pesan;
        keadaanEstimasi = KeadaanMuat.galat;
    }
    _beritahu();
  }

  void _beritahu() {
    if (!_sudahDispose) notifyListeners();
  }

  @override
  void dispose() {
    _sudahDispose = true;
    super.dispose();
  }
}
