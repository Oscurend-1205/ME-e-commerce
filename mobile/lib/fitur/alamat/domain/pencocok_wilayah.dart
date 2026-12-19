import '../../../models/lokasi.dart';

/// Mencocokkan wilayah hasil peta/GPS dengan destinasi RajaOngkir secara ketat.
///
/// Destinasi hanya dipilih bila provinsinya sama dengan hasil peta dan kota atau
/// kecamatannya juga sama. Tidak ada lagi "tebakan" ke kota lain (mis. Jakarta),
/// supaya titik di Lawang, Malang tidak berubah menjadi Lombok.
class PencocokWilayah {
  PencocokWilayah._();

  /// Huruf kecil tanpa awalan wilayah (kota/kabupaten/kecamatan/desa/...) dan simbol.
  static String normal(String? s) {
    var t = (s ?? '').toLowerCase().trim();
    t = t.replaceFirst(
      RegExp(
        r'^(kota administrasi|kota adm\.?|kota|kabupaten|kab\.?|kecamatan|kec\.?|kelurahan|kel\.?|desa|provinsi|prov\.?)\s+',
      ),
      '',
    );
    return t.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  static bool _sama(String a, String b) {
    final x = normal(a), y = normal(b);
    return x.isNotEmpty && x == y;
  }

  static bool provinsiSama(String a, String b) {
    final x = normal(a), y = normal(b);
    if (x.isEmpty || y.isEmpty) return false;
    if (x == y || x.contains(y) || y.contains(x)) return true;
    // Singkatan resmi: "DI Yogyakarta" vs "Daerah Istimewa Yogyakarta", "DKI Jakarta".
    for (final kunci in const ['yogyakarta', 'jakarta']) {
      if (x.contains(kunci) && y.contains(kunci)) return true;
    }
    return false;
  }

  /// Nilai kecocokan; null bila destinasi tidak boleh dipakai.
  static int? skor(
    DestinasiRajaOngkir d, {
    String? kodePos,
    String? kelurahan,
    String? kecamatan,
    String? kota,
    String? provinsi,
  }) {
    final adaProv = normal(provinsi).isNotEmpty;
    if (adaProv && !provinsiSama(d.provinsi, provinsi ?? '')) return null;

    final kotaCocok = _sama(d.namaKota, kota ?? '');
    final kecCocok = _sama(d.kecamatan, kecamatan ?? '');
    final desaCocok = _sama(d.kelurahan, kelurahan ?? '');
    final posCocok =
        (kodePos ?? '').trim().isNotEmpty && d.kodePos.trim() == kodePos!.trim();

    // Provinsi saja tidak cukup: harus ada kota atau kecamatan yang sama.
    if (!kotaCocok && !kecCocok) return null;
    // Kota berbeda padahal kecamatan sama = kecamatan senama di tempat lain.
    if (normal(kota).isNotEmpty && !kotaCocok) return null;

    return (kotaCocok ? 4 : 0) +
        (kecCocok ? 4 : 0) +
        (desaCocok ? 4 : 0) +
        (posCocok ? 2 : 0);
  }

  /// Pilih kandidat terbaik. `apakahSekitar` true bila desa/kecamatan tidak persis sama.
  static HasilCocokanRajaOngkir? pilih(
    List<DestinasiRajaOngkir> kandidat, {
    String? kodePos,
    String? kelurahan,
    String? kecamatan,
    String? kota,
    String? provinsi,
  }) {
    DestinasiRajaOngkir? terbaik;
    var skorTerbaik = -1;
    for (final d in kandidat) {
      final s = skor(
        d,
        kodePos: kodePos,
        kelurahan: kelurahan,
        kecamatan: kecamatan,
        kota: kota,
        provinsi: provinsi,
      );
      if (s != null && s > skorTerbaik) {
        skorTerbaik = s;
        terbaik = d;
      }
    }
    if (terbaik == null) return null;
    final persis =
        _sama(terbaik.kecamatan, kecamatan ?? '') &&
        (normal(kelurahan).isEmpty || _sama(terbaik.kelurahan, kelurahan ?? ''));
    return HasilCocokanRajaOngkir(destinasi: terbaik, apakahSekitar: !persis);
  }
}
