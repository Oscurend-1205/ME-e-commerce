import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'layanan_api.dart';

class HasilLokasiGps {
  final bool berhasil;
  final double? latitude;
  final double? longitude;
  final String? pesanGalat;

  const HasilLokasiGps({
    required this.berhasil,
    this.latitude,
    this.longitude,
    this.pesanGalat,
  });
}

class HasilReverseGeocode {
  final String alamatJalan;
  final String kelurahan;
  final String kecamatan;
  final String kota;
  final String provinsi;
  final String kodePos;
  final String labelKotaLengkap;

  const HasilReverseGeocode({
    this.alamatJalan = '',
    this.kelurahan = '',
    this.kecamatan = '',
    this.kota = '',
    this.provinsi = '',
    this.kodePos = '',
    this.labelKotaLengkap = '',
  });
}

class DestinasiRajaOngkir {
  final String id;
  final String label;
  final String namaKota;
  final String kecamatan;
  final String provinsi;
  final String kodePos;

  const DestinasiRajaOngkir({
    required this.id,
    required this.label,
    required this.namaKota,
    this.kecamatan = '',
    this.provinsi = '',
    this.kodePos = '',
  });

  factory DestinasiRajaOngkir.fromJson(Map<String, dynamic> json) {
    return DestinasiRajaOngkir(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      namaKota: (json['nama'] ?? '').toString(),
      kecamatan: (json['kecamatan'] ?? '').toString(),
      provinsi: (json['provinsi'] ?? '').toString(),
      kodePos: (json['kode_pos'] ?? '').toString(),
    );
  }
}

class HasilCocokanRajaOngkir {
  final DestinasiRajaOngkir destinasi;
  final bool apakahSekitar;

  const HasilCocokanRajaOngkir({
    required this.destinasi,
    this.apakahSekitar = false,
  });
}

/// Layanan GPS (Allow Location), Reverse Geocoding OSM, dan pencocokan destinasi RajaOngkir.
class LayananLokasi {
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
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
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
      final uri = Uri.parse('https://nominatim.openstreetmap.org/reverse').replace(
        queryParameters: {
          'format': 'jsonv2',
          'lat': latitude.toString(),
          'lon': longitude.toString(),
          'accept-language': 'id',
          'addressdetails': '1',
        },
      );

      final respons = await http
          .get(
            uri,
            headers: {
              'User-Agent': 'ME-Atelier-Flutter/1.0',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (respons.statusCode != 200) return null;

      final data = jsonDecode(respons.body) as Map<String, dynamic>;
      final addr = (data['address'] as Map<String, dynamic>?) ?? {};

      final road = (addr['road'] ??
              addr['pedestrian'] ??
              addr['neighbourhood'] ??
              addr['residential'] ??
              '')
          .toString();
      final houseNumber = (addr['house_number'] ?? '').toString();
      final kelurahan = (addr['village'] ??
              addr['suburb'] ??
              addr['quarter'] ??
              '')
          .toString();
      final kecamatan = (addr['city_district'] ??
              addr['district'] ??
              addr['subdistrict'] ??
              addr['municipality'] ??
              '')
          .toString()
          .replaceFirst(RegExp(r'^Kecamatan\s+', caseSensitive: false), '');
      final kotaRaw = (addr['city'] ??
              addr['town'] ??
              addr['regency'] ??
              addr['county'] ??
              addr['state_district'] ??
              '')
          .toString();
      final kotaBersih = kotaRaw
          .replaceFirst(RegExp(r'^(Kota|Kabupaten)\s+', caseSensitive: false), '')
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
      final uri = Uri.parse('https://nominatim.openstreetmap.org/search').replace(
        queryParameters: {
          'format': 'jsonv2',
          'q': '$q, Indonesia',
          'limit': '1',
          'accept-language': 'id',
        },
      );

      final respons = await http
          .get(
            uri,
            headers: {
              'User-Agent': 'ME-Atelier-Flutter/1.0',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (respons.statusCode != 200) return null;
      final list = jsonDecode(respons.body);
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

  /// Cari destinasi RajaOngkir yang paling cocok dengan hasil peta/GPS.
  /// Jika titik persis tidak ditemukan, otomatis mencari wilayah sekitar/terdekat
  /// (kode pos -> kelurahan -> kecamatan -> kota -> provinsi -> fallback).
  static Future<HasilCocokanRajaOngkir?> cocokanDestinasiRajaOngkir({
    String? kodePos,
    String? kelurahan,
    String? kecamatan,
    String? kota,
    String? provinsi,
  }) async {
    String bersihkan(String? s) => (s ?? '')
        .replaceFirst(
          RegExp(r'^(Kota|Kabupaten|Kecamatan|Kelurahan|Desa)\s+',
              caseSensitive: false),
          '',
        )
        .trim();

    final kKodePos = (kodePos ?? '').trim();
    final kKelurahan = bersihkan(kelurahan);
    final kKecamatan = bersihkan(kecamatan);
    final kKota = bersihkan(kota);
    final kProvinsi = bersihkan(provinsi);

    // Tahap 1: Pencarian akurat (kode pos, kelurahan, kecamatan)
    final akuratKandidat = <String>[
      if (kKodePos.isNotEmpty) kKodePos,
      if (kKelurahan.isNotEmpty) kKelurahan,
      if (kKecamatan.isNotEmpty) kKecamatan,
    ];

    for (final kataKunci in akuratKandidat) {
      final res = await LayananApi.ambilKota(search: kataKunci);
      if (res.berhasil && res.data is List && (res.data as List).isNotEmpty) {
        final list = (res.data as List)
            .whereType<Map<String, dynamic>>()
            .map(DestinasiRajaOngkir.fromJson)
            .toList();
        if (list.isNotEmpty) {
          return HasilCocokanRajaOngkir(
            destinasi: list.first,
            apakahSekitar: false,
          );
        }
      }
    }

    // Tahap 2: Pencarian wilayah sekitar (kota, kata pertama kota/kecamatan, provinsi)
    final sekitarKandidat = <String>[
      if (kKota.isNotEmpty) kKota,
      if (kKecamatan.contains(' ')) kKecamatan.split(' ').first,
      if (kKota.contains(' ')) kKota.split(' ').last,
      if (kKota.contains(' ')) kKota.split(' ').first,
      if (kProvinsi.isNotEmpty) kProvinsi,
      if (kProvinsi.contains(' ')) kProvinsi.split(' ').last,
      'jakarta',
    ];

    final sudahDicoba = <String>{...akuratKandidat.map((e) => e.toLowerCase())};
    for (final kataKunci in sekitarKandidat) {
      final k = kataKunci.trim();
      if (k.length < 2 || sudahDicoba.contains(k.toLowerCase())) continue;
      sudahDicoba.add(k.toLowerCase());

      final res = await LayananApi.ambilKota(search: k);
      if (res.berhasil && res.data is List && (res.data as List).isNotEmpty) {
        final list = (res.data as List)
            .whereType<Map<String, dynamic>>()
            .map(DestinasiRajaOngkir.fromJson)
            .toList();
        if (list.isNotEmpty) {
          return HasilCocokanRajaOngkir(
            destinasi: list.first,
            apakahSekitar: true,
          );
        }
      }
    }

    return null;
  }
}
