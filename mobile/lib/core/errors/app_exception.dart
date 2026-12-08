/// Backend-ийн `{"error": {...}}` форматыг нэг төрөлд буулгана.
class AppException implements Exception {
  const AppException({
    required this.message,
    this.code = 'error',
    this.statusCode,
    this.fieldErrors,
  });

  final String message;
  final String code;
  final int? statusCode;

  /// Талбар тус бүрийн алдаа — формд шууд харуулна.
  final Map<String, List<String>>? fieldErrors;

  bool get isNetworkError => code == 'network';
  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  /// Тухайн талбарын эхний алдааг авна.
  String? errorFor(String field) {
    final errors = fieldErrors?[field];
    return (errors == null || errors.isEmpty) ? null : errors.first;
  }

  factory AppException.network() => const AppException(
    message: 'Интернэт холболтоо шалгана уу.',
    code: 'network',
  );

  factory AppException.timeout() => const AppException(
    message: 'Сервер удаан хариулж байна. Дахин оролдоно уу.',
    code: 'timeout',
  );

  factory AppException.unknown() => const AppException(
    message: 'Алдаа гарлаа. Түр хүлээгээд дахин оролдоно уу.',
  );

  @override
  String toString() => 'AppException($code): $message';
}
