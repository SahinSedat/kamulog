import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Kamulog V2 — Profil uzak veri kaynağı.
///
/// Profil güncelleme ve avatar yükleme işlemlerini yönetir.
/// **Kritik:** Jeton (credits) ve isPremium ASLA payload'a eklenmez.
class ProfileRemoteDataSource {
  ProfileRemoteDataSource({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;

  /// Server-side izin verilen alanlar — SADECE bunlar PUT ile gönderilebilir.
  static const _allowedFields = {
    'name',
    'firstName',
    'lastName',
    'city',
    'district',
    'address',
    'postalCode',
    'institutionName',
    'employmentType',
    'title',
    'tcKimlik',
    'yearsWorking',
    'hizmetSinifi',
    'unvan',
    'istihdamTuru',
    'atamaYontemi',
    'isAriyor',
    'kvkkAccepted',
    'userAgreementAccepted',
  };

  // ── 1. Genel Profil Güncelleme ────────────────────────────

  /// `PUT /api/auth/user/profile`
  ///
  /// Sadece izin verilen alanları gönderir.
  /// **Asla** credits, isPremium vb. hassas alanlar dahil edilmez.
  Future<Map<String, dynamic>> updateGeneralProfile(
    String userId,
    Map<String, dynamic> fields,
  ) async {
    // Whitelist filtresi — güvenlik katmanı
    final safePayload = <String, dynamic>{};
    for (final key in fields.keys) {
      if (_allowedFields.contains(key)) {
        safePayload[key] = fields[key];
      }
    }

    if (safePayload.isEmpty) {
      throw DioException(
        requestOptions: RequestOptions(path: ''),
        message: 'Güncellenecek alan bulunamadı.',
      );
    }

    final response = await _apiClient.put(
      ApiEndpoints.userProfile,
      data: safePayload,
    );
    return _extractData(response);
  }

  // ── 2. Avatar Yükle ───────────────────────────────────────

  /// `POST /api/auth/user/profile-image`
  ///
  /// Fotoğrafı base64 olarak JSON body ile gönderir.
  /// Sunucu `{ imageBase64 }` bekliyor.
  Future<Map<String, dynamic>> uploadAvatar(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final base64Image = base64Encode(bytes);

    final response = await _apiClient.post(
      ApiEndpoints.userProfileImage,
      data: {'imageBase64': base64Image},
    );
    return _extractData(response);
  }

  // ── Yardımcı ──────────────────────────────────────────────

  /// `POST /api/auth/user/change-email`
  ///
  /// Yeni e-posta adresine doğrulama kodu gönderir.
  Future<Map<String, dynamic>> requestChangeEmail(String newEmail) async {
    final response = await _apiClient.post(
      ApiEndpoints.userChangeEmail,
      data: {'newEmail': newEmail},
    );
    return _extractData(response);
  }

  /// `PUT /api/auth/user/change-email`
  ///
  /// OTP doğrulayıp yeni email'i aktifleştirir.
  Future<Map<String, dynamic>> verifyChangeEmail(
    String newEmail,
    String code,
  ) async {
    final response = await _apiClient.put(
      ApiEndpoints.userChangeEmail,
      data: {'newEmail': newEmail, 'code': code},
    );
    return _extractData(response);
  }

  /// `POST /api/auth/user/update-phone`
  ///
  /// Yeni telefon numarasına doğrulama kodu gönderir.
  Future<Map<String, dynamic>> requestUpdatePhone(String newPhone) async {
    final response = await _apiClient.post(
      ApiEndpoints.userUpdatePhone,
      data: {'newPhone': newPhone},
    );
    return _extractData(response);
  }

  /// `PUT /api/auth/user/update-phone`
  ///
  /// OTP doğrulayıp yeni telefon numarasını aktifleştirir.
  Future<Map<String, dynamic>> verifyUpdatePhone(
    String phone,
    String code,
  ) async {
    final response = await _apiClient.put(
      ApiEndpoints.userUpdatePhone,
      data: {'phone': phone, 'code': code},
    );
    return _extractData(response);
  }

  Map<String, dynamic> _extractData(Response response) {
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    throw DioException(
      requestOptions: response.requestOptions,
      message: 'Beklenmeyen yanıt formatı.',
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Provider
// ──────────────────────────────────────────────────────────────

final profileRemoteDataSourceProvider = Provider<ProfileRemoteDataSource>((
  ref,
) {
  return ProfileRemoteDataSource(apiClient: ref.watch(apiClientProvider));
});
