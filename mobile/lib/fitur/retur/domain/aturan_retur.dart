/// Aturan murni form pengajuan retur (tanpa Flutter).
class AturanRetur {
  AturanRetur._();

  static const keteranganMinimal = 10;
  static const rekeningMinimal = 6;

  static String? wajib(String? nilai, String pesan) =>
      (nilai == null || nilai.trim().isEmpty) ? pesan : null;

  static String? validasiKeterangan(String? v) =>
      (v == null || v.trim().length < keteranganMinimal)
      ? 'Keterangan minimal $keteranganMinimal karakter.'
      : null;

  static String? validasiRekening(String? v) =>
      (v?.trim() ?? '').length < rekeningMinimal
      ? 'Nomor rekening harus 6–20 digit.'
      : null;

  /// Pesan galat validasi server per kolom (pesan pertama tiap kolom).
  static Map<String, String> petakanGalat(Map<String, dynamic>? errors) {
    final galat = <String, String>{};
    errors?.forEach((kunci, nilai) {
      if (nilai is List && nilai.isNotEmpty) galat[kunci] = '${nilai.first}';
    });
    return galat;
  }
}
