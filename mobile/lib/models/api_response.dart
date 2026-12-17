class ApiResponse<T> {
  final String status;
  final String code;
  final String message;
  final T? data;
  final Map<String, dynamic>? errors;

  /// true bila data berasal dari cache SQLite karena server tidak terjangkau.
  final bool dariCache;

  ApiResponse({
    required this.status,
    required this.code,
    required this.message,
    this.data,
    this.errors,
    this.dariCache = false,
  });

  bool get berhasil => status == 'sukses';

  /// true bila perubahan hanya disimpan lokal dan menunggu koneksi kembali.
  bool get tertunda => berhasil && code == '202';

  /// Tambahkan catatan "tertunda" ke [pesan] bila respons ini tertunda.
  String denganCatatanTertunda(String pesan) =>
      tertunda ? '$pesan Tertunda, menunggu kembali online.' : pesan;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic)? fromJsonT,
  ) {
    return ApiResponse(
      status: json['status'] ?? '',
      code: json['code']?.toString() ?? '',
      message: json['message'] ?? '',
      data: json['data'] != null
          ? (fromJsonT != null ? fromJsonT(json['data']) : json['data'] as T?)
          : null,
      errors: json['errors'] != null
          ? Map<String, dynamic>.from(json['errors'])
          : null,
    );
  }
}
