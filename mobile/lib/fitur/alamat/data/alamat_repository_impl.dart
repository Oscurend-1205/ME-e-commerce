import 'package:flutter/foundation.dart';

import '../../../core/hasil.dart';
import '../../../models/alamat.dart';
import '../../../services/layanan_api.dart';
import '../../../services/layanan_lokasi.dart';
import '../../../services/state_alamat.dart';
import '../domain/alamat_repository.dart';
import '../domain/lokasi_repository.dart';

/// Implementasi memakai [StateAlamat] (server `/api/alamat` + cache lokal).
class AlamatRepositoryImpl implements AlamatRepository {
  const AlamatRepositoryImpl();

  @override
  ValueListenable<List<Alamat>> get daftar => StateAlamat.daftarNotifier;

  @override
  ValueListenable<bool> get sedangMemuat => StateAlamat.memuatNotifier;

  @override
  Future<void> muat() => StateAlamat.muat();

  @override
  Future<Hasil<Alamat>> simpan(Alamat alamat) async {
    final hasil = await StateAlamat.simpan(alamat);
    final tersimpan = hasil.alamat;
    if (tersimpan != null) return Sukses(tersimpan);
    return Gagal(hasil.galat ?? 'Gagal menyimpan alamat.');
  }

  Hasil<void> _galat(String? galat) =>
      galat == null ? const Sukses<void>(null) : Gagal(galat);

  @override
  Future<Hasil<void>> jadikanUtama(Alamat alamat) async =>
      _galat(await StateAlamat.jadikanUtama(alamat));

  @override
  Future<Hasil<void>> hapus(Alamat alamat) async =>
      _galat(await StateAlamat.hapus(alamat));
}

/// Implementasi memakai [LayananLokasi] dan [LayananApi].
class LokasiRepositoryImpl implements LokasiRepository {
  const LokasiRepositoryImpl();

  @override
  Future<HasilLokasiGps> lokasiSaatIni() => LayananLokasi.ambilLokasiSaatIni();

  @override
  Future<HasilReverseGeocode?> reverseGeocode(double lat, double lng) =>
      LayananLokasi.reverseGeocode(lat, lng);

  @override
  Future<HasilCocokanRajaOngkir?> cocokanDestinasi({
    String? kodePos,
    String? kelurahan,
    String? kecamatan,
    String? kota,
    String? provinsi,
  }) => LayananLokasi.cocokanDestinasiRajaOngkir(
    kodePos: kodePos,
    kelurahan: kelurahan,
    kecamatan: kecamatan,
    kota: kota,
    provinsi: provinsi,
  );

  @override
  Future<({double lat, double lng})?> geocodeAlamat(String kueri) =>
      LayananLokasi.geocodeAlamat(kueri);

  @override
  Future<Hasil<List<DestinasiRajaOngkir>>> cariDestinasi(
    String kataKunci,
  ) async {
    final r = await LayananApi.ambilKota(search: kataKunci);
    if (r.berhasil && r.data is List) {
      return Sukses(
        (r.data as List)
            .whereType<Map<String, dynamic>>()
            .map(DestinasiRajaOngkir.fromJson)
            .toList(),
      );
    }
    return Gagal(
      r.message.isNotEmpty ? r.message : 'Gagal memuat destinasi RajaOngkir.',
    );
  }
}
