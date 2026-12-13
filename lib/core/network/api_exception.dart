enum ApiErrorKind {
  network,

  timeout,

  unauthorized,

  forbidden,

  notFound,

  conflict,

  validation,

  server,

  invalidResponse,
}

class ApiException implements Exception {
  const ApiException(
    this.kind,
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
    this.debugDetail,
  });

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  final Map<String, String> fieldErrors;

  final String? debugDetail;

  static String defaultMessage(ApiErrorKind kind) => switch (kind) {
    ApiErrorKind.network => 'Tidak bisa terhubung ke server. Periksa koneksi internet, lalu coba lagi.',
    ApiErrorKind.timeout => 'Server terlalu lama menjawab. Coba lagi sebentar.',
    ApiErrorKind.unauthorized => 'Sesi kamu berakhir. Silakan masuk lagi.',
    ApiErrorKind.forbidden => 'Kamu tidak punya akses ke data ini.',
    ApiErrorKind.notFound => 'Data tidak ditemukan.',
    ApiErrorKind.conflict => 'Data sudah berubah. Muat ulang, lalu coba lagi.',
    ApiErrorKind.validation => 'Periksa kembali isianmu.',
    ApiErrorKind.server => 'Server sedang bermasalah. Coba lagi nanti.',
    ApiErrorKind.invalidResponse =>
      'Jawaban server tidak dikenali. Coba lagi nanti.',
  };

  @override
  String toString() => message;
}
