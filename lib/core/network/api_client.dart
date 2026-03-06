import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../storage/secure_storage_service.dart';

/// Kamulog V2 — Merkezi HTTP istemcisi.
///
/// Her isteğe [_AuthInterceptor] aracılığıyla
/// `Authorization: Token <userId>` ve `x-user-phone` header'ları eklenir.
class ApiClient {
  ApiClient({required SecureStorageService storage})
    : _dio = Dio(
        BaseOptions(
          baseUrl: ApiEndpoints.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      ) {
    _dio.interceptors.addAll([
      _AuthInterceptor(storage),
      LogInterceptor(requestBody: true, responseBody: true, logPrint: (_) {}),
    ]);
  }

  final Dio _dio;

  // ─── HTTP Yardımcıları ──────────────────────────────────────

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) => _dio.get<T>(path, queryParameters: queryParameters);

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) {
    // FormData gönderiliyorsa Content-Type header'ını kaldır;
    // Dio otomatik olarak multipart/form-data + boundary ekler.
    Options? options;
    if (data is FormData) {
      options = Options(
        headers: {'Content-Type': null}, // Default header'ı sil
      );
    }
    return _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) => _dio.put<T>(path, data: data, queryParameters: queryParameters);

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) => _dio.patch<T>(path, data: data, queryParameters: queryParameters);

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) => _dio.delete<T>(path, data: data, queryParameters: queryParameters);
}

// ──────────────────────────────────────────────────────────────
// İnterceptor: her isteğe auth header'ları ekler.
// ──────────────────────────────────────────────────────────────

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._storage);

  final SecureStorageService _storage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.getToken();
    final phone = await _storage.getPhone();

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Token $token';
    }
    if (phone != null && phone.isNotEmpty) {
      options.headers['x-user-phone'] = phone;
    }

    handler.next(options);
  }
}
