import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';

import '../fitur/alamat/domain/pencocok_wilayah.dart';
import '../models/lokasi.dart';
import 'layanan_api.dart';

export '../models/lokasi.dart';

/// Layanan GPS (Allow Location), Reverse Geocoding OSM, dan pencocokan destinasi RajaOngkir.
class LayananLokasi {
  static final Dio _dio = Dio(
    BaseOptions(
      headers: const {
        'User-Agent': 'ME-Atelier-Flutter/1.0',
        'Accept': 'application/json',
      },
      validateStatus: (_) => true,
    ),
  );

  /// Meminta izin GPS (Allow Location) dan mengambil koordinat user saat ini.
  static Future<HasilLokasiGps> ambilLokasiSaatIni() async {
    try {
      final layananAktif = await Geolocator.isLocationServiceEnabled();
      if (!layananAktif) {
        return const HasilLokasiGps(
          berhasil: false,
          pesanGalat:
              'Layanan GPS tidak aktif. Aktifkan lokasi/GPS pada perangkat Anda.',
        );
      }

      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }

      if (izin == LocationPermission.denied) {
        return const HasilLokasiGps(
          berhasil: false,
          pesanGalat:
              'Izin akses lokasi ditolak. Izinkan lokasi agar peta dapat mendeteksi posisi Anda.',
        );
      }

      if (izin == LocationPermission.deniedForever) {
        return const HasilLokasiGps(
          berhasil: false,
          pesanGalat:
              'Izin lokasi ditolak permanen. Buka Pengaturan aplikasi untuk mengizinkan akses lokasi.',
        );
      }

      final posisi = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 20),
        ),
      );

      return HasilLokasiGps(
        berhasil: true,
        latitude: posisi.latitude,
        longitude: posisi.longitude,
      );
    } catch (e) {
      return HasilLokasiGps(
        berhasil: false,
        pesanGalat: 'Gagal mengambil lokasi GPS: $e',
      );
    }
  }

  /// Reverse geocoding koordinat (lat, lng) ke alamat Indonesia via OpenStreetMap Nominatim.
  static Future<HasilReverseGeocode?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    try {
      final respons = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': latitude.toString(),
          'lon': longitude.toString(),
          'accept-language': 'id',
          'addressdetails': '1',
          'zoom': '18',
        },
        options: Options(receiveTimeout: const Duration(seconds: 10)),
      );

      if (respons.statusCode != 200 || respons.data is! Map) return null;

      final data = Map<String, dynamic>.from(respons.data as Map);
      final addr = (data['address'] as Map<String, dynamic>?) ?? {};

      final road =
          (addr['road'] ??
                  addr['pedestrian'] ??
                  addr['neighbourhood'] ??
                  addr['residential'] ??
                  '')
              .toString();
      final houseNumber = (addr['house_number'] ?? '').toString();
      final kelurahan =
          (addr['village'] ?? addr['suburb'] ?? addr['quarter'] ?? '')
              .toString();
      // 'town' di Indonesia umumnya kecamatan (mis. Lawang), bukan kabupaten.
      final kotaUtama =
          (addr['city'] ??
                  addr['regency'] ??
                  addr['county'] ??
                  addr['state_district'] ??
                  '')
              .toString();
      final kecamatanRaw =
          (addr['city_district'] ??
                  addr['district'] ??
                  addr['subdistrict'] ??
                  addr['municipality'] ??
                  (kotaUtama.isNotEmpty ? addr['town'] : null) ??
                  '')
              .toString();
      final kecamatan = kecamatanRaw.replaceFirst(
        RegExp(r'^Kecamatan\s+', caseSensitive: false),
        '',
      );
      final kotaRaw = kotaUtama.isNotEmpty
          ? kotaUtama
          : (addr['town'] ?? '').toString();
      final kotaBersih = kotaRaw
          .replaceFirst(
            RegExp(r'^(Kota|Kabupaten)\s+', caseSensitive: false),
            '',
          )
          .trim();
      final provinsi = (addr['state'] ?? '').toString();
      final kodePos = (addr['postcode'] ?? '').toString();

      final jalanLengkap = [
        if (road.isNotEmpty) road,
        if (houseNumber.isNotEmpty) 'No. $houseNumber',
        if (kelurahan.isNotEmpty) kelurahan,
      ].join(', ');

      final fallbackDisplay = (data['display_name'] ?? '').toString();

      final labelKota = [
        if (kotaBersih.isNotEmpty) kotaBersih,
        if (kecamatan.isNotEmpty) kecamatan,
        if (kodePos.isNotEmpty) kodePos,
      ].join(', ');

      return HasilReverseGeocode(
        alamatJalan: jalanLengkap.isNotEmpty ? jalanLengkap : fallbackDisplay,
        kelurahan: kelurahan,
        kecamatan: kecamatan,
        kota: kotaBersih.isNotEmpty ? kotaBersih : kotaRaw,
        provinsi: provinsi,
        kodePos: kodePos,
        labelKotaLengkap: labelKota,
      );
    } catch (_) {
      return null;
    }
  }

  /// Forward geocoding teks alamat/kota ke koordinat (lat, lng) via OpenStreetMap Nominatim.
  static Future<({double lat, double lng})?> geocodeAlamat(String query) async {
    final q = query.trim();
    if (q.isEmpty) return null;
    try {
      final respons = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'format': 'jsonv2',
          'q': '$q, Indonesia',
          'limit': '1',
          'accept-language': 'id',
        },
        options: Options(receiveTimeout: const Duration(seconds: 8)),
      );

      if (respons.statusCode != 200) return null;
      final list = respons.data;
      if (list is List && list.isNotEmpty && list.first is Map) {
        final item = list.first as Map;
        final lat = double.tryParse((item['lat'] ?? '').toString());
        final lng = double.tryParse((item['lon'] ?? '').toString());
        if (lat != null && lng != null) {
          return (lat: lat, lng: lng);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Cari destinasi RajaOngkir yang cocok dengan hasil peta/GPS.
  /// Semua kandidat (kode pos, desa, kecamatan, kota) dinilai oleh
  /// [PencocokWilayah]; destinasi di provinsi/kota lain tidak pernah dipilih.
  static Future<HasilCocokanRajaOngkir?> cocokanDestinasiRajaOngkir({
    String? kodePos,
    String? kelurahan,
    String? kecamatan,
    String? kota,
    String? provinsi,
  }) async {
    final kataKunci = <String>{
      for (final k in [kecamatan, kelurahan, kodePos, kota])
        if ((k ?? '').trim().length >= 2)
          k!
              .replaceFirst(
                RegExp(
                  r'^(Kota|Kabupaten|Kecamatan|Kelurahan|Desa)\s+',
                  caseSensitive: false,
                ),
                '',
              )
              .trim(),
    };

    final kandidat = <String, DestinasiRajaOngkir>{};
    for (final kata in kataKunci) {
      final res = await LayananApi.ambilKota(search: kata);
      if (res.berhasil && res.data is List) {
        for (final j in (res.data as List).whereType<Map<String, dynamic>>()) {
          final d = DestinasiRajaOngkir.fromJson(j);
          kandidat[d.id] = d;
        }
      }
    }

    return PencocokWilayah.pilih(
      kandidat.values.toList(),
      kodePos: kodePos,
      kelurahan: kelurahan,
      kecamatan: kecamatan,
      kota: kota,
      provinsi: provinsi,
    );
  }
}
