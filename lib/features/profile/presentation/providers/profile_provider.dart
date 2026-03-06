import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/profile_remote_datasource.dart';

/// Profil işlem durumu.
class ProfileState {
  const ProfileState({this.isLoading = false, this.error, this.success});

  final bool isLoading;
  final String? error;
  final String? success;

  ProfileState copyWith({
    bool? isLoading,
    String? error,
    String? success,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      success: clearSuccess ? null : (success ?? this.success),
    );
  }
}

/// Kamulog V2 — Profil durum yönetimi.
///
/// Profil güncelleme ve avatar yükleme işlemlerini yönetir.
/// Her başarılı işlemden sonra global `authProvider` yenilenir.
class ProfileNotifier extends StateNotifier<ProfileState> {
  ProfileNotifier(this._dataSource, this._ref) : super(const ProfileState());

  final ProfileRemoteDataSource _dataSource;
  final Ref _ref;

  // ── Profil Güncelle ───────────────────────────────────────

  /// Admin whitelist alanlarıyla profil günceller.
  /// Başarılı olursa global auth state'ini sunucudan tazeler.
  Future<bool> updateProfile(String userId, Map<String, dynamic> fields) async {
    state = const ProfileState(isLoading: true);

    try {
      await _dataSource.updateGeneralProfile(userId, fields);

      // Global state'i sunucudan tazele
      await _ref.read(authProvider.notifier).refreshProfile();

      state = const ProfileState(success: 'Profil güncellendi.');
      return true;
    } on DioException catch (e) {
      state = ProfileState(error: _extractError(e));
      return false;
    }
  }

  // ── Avatar Yükle ──────────────────────────────────────────

  /// Dosya yolundan fotoğraf yükler.
  /// Başarılı olursa global auth state'ini sunucudan tazeler.
  Future<bool> uploadAvatar(String filePath) async {
    state = const ProfileState(isLoading: true);

    try {
      await _dataSource.uploadAvatar(filePath);

      // Global state'i sunucudan tazele
      await _ref.read(authProvider.notifier).refreshProfile();

      state = const ProfileState(success: 'Fotoğraf güncellendi.');
      return true;
    } on DioException catch (e) {
      state = ProfileState(error: _extractError(e));
      return false;
    }
  }

  // ── E-posta / Telefon Değiştirme ───────────────────────────

  /// Yeni e-posta'ya doğrulama kodu gönderir. Sunucu yanıtını döner.
  Future<Map<String, dynamic>?> requestChangeEmail(String newEmail) async {
    state = const ProfileState(isLoading: true);
    try {
      final data = await _dataSource.requestChangeEmail(newEmail);
      state = ProfileState(
        success: data['message']?.toString() ?? 'Doğrulama kodu gönderildi.',
      );
      return data;
    } on DioException catch (e) {
      state = ProfileState(error: _extractError(e));
      return null;
    }
  }

  /// Email OTP doğrulama.
  Future<bool> verifyChangeEmail(String newEmail, String code) async {
    state = const ProfileState(isLoading: true);
    try {
      await _dataSource.verifyChangeEmail(newEmail, code);
      await _ref.read(authProvider.notifier).refreshProfile();
      state = const ProfileState(success: 'E-posta adresiniz güncellendi.');
      return true;
    } on DioException catch (e) {
      state = ProfileState(error: _extractError(e));
      return false;
    }
  }

  /// Yeni telefon numarasına doğrulama kodu gönderir. Sunucu yanıtını döner.
  Future<Map<String, dynamic>?> requestUpdatePhone(String newPhone) async {
    state = const ProfileState(isLoading: true);
    try {
      final data = await _dataSource.requestUpdatePhone(newPhone);
      state = ProfileState(
        success: data['message']?.toString() ?? 'Doğrulama kodu gönderildi.',
      );
      return data;
    } on DioException catch (e) {
      state = ProfileState(error: _extractError(e));
      return null;
    }
  }

  /// Telefon OTP doğrulama.
  Future<bool> verifyUpdatePhone(String phone, String code) async {
    state = const ProfileState(isLoading: true);
    try {
      await _dataSource.verifyUpdatePhone(phone, code);
      await _ref.read(authProvider.notifier).refreshProfile();
      state = const ProfileState(success: 'Telefon numaranız güncellendi.');
      return true;
    } on DioException catch (e) {
      state = ProfileState(error: _extractError(e));
      return false;
    }
  }

  // ── Yardımcı ──────────────────────────────────────────────

  void clearMessages() {
    state = const ProfileState();
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['error'] != null) {
      return data['error'].toString();
    }
    return 'Bir hata oluştu. Lütfen tekrar deneyin.';
  }
}

// ──────────────────────────────────────────────────────────────
// Global Provider
// ──────────────────────────────────────────────────────────────

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileState>((
  ref,
) {
  return ProfileNotifier(ref.watch(profileRemoteDataSourceProvider), ref);
});
