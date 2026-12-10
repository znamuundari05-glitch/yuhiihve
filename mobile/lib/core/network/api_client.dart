import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../config/api_config.dart';
import '../errors/app_exception.dart';
import '../storage/token_storage.dart';

/// Dio-г тохируулж, токен хавсаргах ба 401 дээр автоматаар шинэчлэх логиктой.
class ApiClient {
  ApiClient({required TokenStorage tokenStorage, Dio? dio, this.onAuthFailure})
    : _tokenStorage = tokenStorage,
      _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = ApiConfig.baseUrl
      ..connectTimeout = ApiConfig.connectTimeout
      ..receiveTimeout = ApiConfig.receiveTimeout
      ..headers = {'Content-Type': 'application/json', 'Accept-Language': 'mn'};

    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _onRequest, onError: _onError),
    );

    if (kDebugMode) {
      // requestBody: false байх НЬ ЧУХАЛ — үгүй бол нэвтрэх/бүртгүүлэх
      // хүсэлтийн нууц үг консол болон лог файлд ил бичигдэнэ.
      // Хэрэв тухайн үед бие нь хэрэгтэй бол түр асааж, дараа нь буцааж унтраа.
      _dio.interceptors.add(
        PrettyDioLogger(requestBody: false, responseBody: false, compact: true),
      );
    }
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;

  /// Токен бүрэн хүчингүй болоход дуудагдана — нэвтрэх дэлгэц рүү шилжүүлнэ.
  final VoidCallback? onAuthFailure;

  Dio get dio => _dio;

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Токен уншихад гарсан алдаа нь ХҮСЭЛТИЙГ УНАГААХ ЁСГҮЙ.
    // Эс бөгөөс хадгалалтын нэг алдаа апп даяар бүх дуудлагыг зогсооно.
    try {
      final token = await _tokenStorage.readAccess();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } catch (e) {
      debugPrint('ApiClient: токен уншиж чадсангүй ($e) — токенгүй үргэлжилнэ');
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final isAuthEndpoint = error.requestOptions.path.contains('/auth/');

    if (error.response?.statusCode == 401 && !isAuthEndpoint) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        try {
          // Шинэ токеноор анхны хүсэлтийг дахин илгээнэ
          final token = await _tokenStorage.readAccess();
          final options = error.requestOptions;
          options.headers['Authorization'] = 'Bearer $token';
          // FormData нэг л удаа уншигддаг — дахин илгээхийн тулд хувилна.
          // Үгүй бол зураг байршуулах үед токен сэргээгдэхэд StateError гарна.
          if (options.data is FormData) {
            options.data = (options.data as FormData).clone();
          }
          final response = await _dio.fetch(options);
          return handler.resolve(response);
        } on DioException catch (e) {
          return handler.next(e);
        }
      }
      await _tokenStorage.clear();
      onAuthFailure?.call();
    }
    handler.next(error);
  }

  /// Refresh токеноор шинэ access токен авна. Энд тусдаа Dio ашиглах нь
  /// interceptor давхар ажиллаж хязгааргүй давталт үүсгэхээс сэргийлнэ.
  Future<bool> _refreshToken() async {
    final refresh = await _tokenStorage.readRefresh();
    if (refresh == null) return false;

    try {
      final plain = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl));
      final response = await plain.post(
        ApiConfig.refreshToken,
        data: {'refresh': refresh},
      );
      final access = response.data['access'] as String?;
      if (access == null) return false;

      // ROTATE_REFRESH_TOKENS идэвхтэй тул шинэ refresh ч ирж болно
      final newRefresh = response.data['refresh'] as String?;
      if (newRefresh != null) {
        await _tokenStorage.save(access: access, refresh: newRefresh);
      } else {
        await _tokenStorage.saveAccess(access);
      }
      return true;
    } on DioException {
      return false;
    }
  }

  // --------------------------------------------------------------------
  // Хүсэлтийн товч аргууд
  // --------------------------------------------------------------------

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) async {
    return _run(() => _dio.get<T>(path, queryParameters: query));
  }

  Future<T> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    return _run(() => _dio.post<T>(path, data: data, queryParameters: query));
  }

  Future<T> patch<T>(String path, {Object? data}) async {
    return _run(() => _dio.patch<T>(path, data: data));
  }

  Future<T> put<T>(String path, {Object? data}) async {
    return _run(() => _dio.put<T>(path, data: data));
  }

  Future<void> delete(String path) async {
    await _run(() => _dio.delete(path));
  }

  Future<T> _run<T>(Future<Response<T>> Function() request) async {
    try {
      final response = await request();
      return response.data as T;
    } on DioException catch (e) {
      throw _toAppException(e);
    }
  }

  AppException _toAppException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AppException.timeout();
      case DioExceptionType.connectionError:
        return AppException.network();
      default:
        break;
    }

    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final error = data['error'] as Map;
      final details = error['details'];

      Map<String, List<String>>? fieldErrors;
      if (details is Map) {
        fieldErrors = details.map(
          (key, value) => MapEntry(
            key.toString(),
            value is List
                ? value.map((v) => v.toString()).toList()
                : [value.toString()],
          ),
        );
      }

      return AppException(
        message: error['message']?.toString() ?? 'Алдаа гарлаа.',
        code: error['code']?.toString() ?? 'error',
        statusCode: e.response?.statusCode,
        fieldErrors: fieldErrors,
      );
    }

    return AppException(
      message: 'Алдаа гарлаа. (${e.response?.statusCode ?? '—'})',
      statusCode: e.response?.statusCode,
    );
  }
}
