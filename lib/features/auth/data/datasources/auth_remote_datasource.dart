import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/user_model.dart';

/// Kamulog V2 — Auth uzak veri kaynağı.
///
/// Sunucudaki auth endpoint'lerine Dio ile bağlanır.
/// OTP gönderme, doğrulama ve profil çekme işlemlerini sağlar.
class AuthRemoteDataSource {
  AuthRemoteDataSource({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  // ── 1. WhatsApp OTP Gönder ───────────────────────────────────

  /// `POST /api/auth/user/whatsapp`
  ///
  /// **Body:** `{ "phone": "905XXXXXXXXX" }`
  /// **Yanıt:** `{ success, sent, phone, message, code? }`
  ///
  /// WhatsApp bot çalışmıyorsa `code` döner (fallback).
  Future<Map<String, dynamic>> sendWhatsappOtp(String phone) async {
    final response = await _apiClient.post(
      ApiEndpoints.authWhatsapp,
      data: {'phone': phone},
    );
    return _extractData(response);
  }

  // ── 2. WhatsApp OTP Doğrula ──────────────────────────────────

  /// `PUT /api/auth/user/whatsapp`
  ///
  /// **Body:** `{ "phone": "905XXXXXXXXX", "code": "123456" }`
  /// **Yanıt:** `{ success, token, user: {...}, is_new_user }`
  Future<Map<String, dynamic>> verifyWhatsappOtp(
    String phone,
    String code,
  ) async {
    final response = await _apiClient.put(
      ApiEndpoints.authWhatsapp,
      data: {'phone': phone, 'code': code},
    );
    return _extractData(response);
  }

  // ── 3. Email OTP Gönder ──────────────────────────────────────

  /// `POST /api/auth/user/email`
  ///
  /// **Body:** `{ "email": "kullanici@ornek.com" }`
  /// **Yanıt:** `{ success, sent, email, message, code? }`
  Future<Map<String, dynamic>> sendEmailOtp(String email) async {
    final response = await _apiClient.post(
      ApiEndpoints.authEmail,
      data: {'email': email},
    );
    return _extractData(response);
  }

  // ── 4. Email OTP Doğrula ─────────────────────────────────────

  /// `PUT /api/auth/user/email`
  ///
  /// **Body:** `{ "email": "kullanici@ornek.com", "code": "123456" }`
  /// **Yanıt:** `{ success, token, user: {...}, is_new_user }`
  Future<Map<String, dynamic>> verifyEmailOtp(String email, String code) async {
    final response = await _apiClient.put(
      ApiEndpoints.authEmail,
      data: {'email': email, 'code': code},
    );
    return _extractData(response);
  }

  // ── 5. Profil Getir ──────────────────────────────────────────

  /// `GET /api/auth/user/profile`
  ///
  /// Interceptor token'ı otomatik ekler.
  /// **Yanıt:** `{ user: {...}, token: userId }`
  Future<UserModel> fetchProfile() async {
    final response = await _apiClient.get(ApiEndpoints.userProfile);
    final data = _extractData(response);

    final userJson = data['user'] as Map<String, dynamic>?;
    if (userJson == null) {
      throw DioException(
        requestOptions: RequestOptions(path: ApiEndpoints.userProfile),
        message: 'Profil verisi bulunamadı.',
      );
    }

    return UserModel.fromJson(userJson);
  }

  // ── Yardımcı ─────────────────────────────────────────────────

  Map<String, dynamic> _extractData(Response response) {
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    throw DioException(
      requestOptions: response.requestOptions,
      message: 'Beklenmeyen yanıt formatı.',
    );
  }
}
