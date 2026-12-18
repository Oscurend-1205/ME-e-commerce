class EstimasiCheckout {
  final int subtotal;
  final int ongkir;
  final int total;

  /// Biaya tetap per pesanan yang diatur admin (sudah termasuk dalam [total]).
  final int biayaPenanganan;

  /// Potongan kode promo (sudah dikurangkan dari [total]).
  final int diskon;
  final String? kodePromo;

  const EstimasiCheckout({
    required this.subtotal,
    required this.ongkir,
    required this.total,
    this.biayaPenanganan = 0,
    this.diskon = 0,
    this.kodePromo,
  });

  factory EstimasiCheckout.fromJson(Map<String, dynamic> json) {
    int bacaNilai(String kunci) {
      final nilai = json[kunci];
      if (nilai is num) return nilai.toInt();
      throw FormatException('Nilai $kunci tidak valid pada estimasi checkout.');
    }

    return EstimasiCheckout(
      subtotal: bacaNilai('subtotal'),
      ongkir: bacaNilai('ongkir'),
      total: bacaNilai('total'),
      biayaPenanganan: (json['biaya_penanganan'] as num?)?.toInt() ?? 0,
      diskon: (json['diskon'] as num?)?.toInt() ?? 0,
      kodePromo: json['kode_promo']?.toString(),
    );
  }
}
