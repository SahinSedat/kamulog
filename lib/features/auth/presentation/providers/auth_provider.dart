import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../domain/entities/user_model.dart';
import '../../../chat/presentation/providers/chat_provider.dart';

// ──────────────────────────────────────────────────────────────
// Infrastructure Providers
// ──────────────────────────────────────────────────────────────

final secureStorageProvider = Provider<SecureStorageService>(
  (_) => SecureStorageService(),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(storage: ref.watch(secureStorageProvider)),
);

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(apiClient: ref.watch(apiClientProvider)),
);

// ──────────────────────────────────────────────────────────────
// Auth State
// ──────────────────────────────────────────────────────────────

class AuthState {
  const AuthState({
    this.isLoading = false,
    this.error,
    this.currentUser,
    this.otpSent = false,
    this.fallbackCode,
  });

  /// Yükleniyor göstergesi.
  final bool isLoading;

  /// Hata mesajı (varsa).
  final String? error;

  /// Giriş yapmış kullanıcı bilgisi (yoksa `null`).
  final UserModel? currentUser;

  /// OTP gönderildi mi.
  final bool otpSent;

  /// WhatsApp bot çalışmıyorsa sunucunun döndürdüğü fallback kodu.
  final String? fallbackCode;

  /// Kullanıcı giriş yapmış mı?
  bool get isAuthenticated => currentUser != null;

  AuthState copyWith({
    bool? isLoading,
    String? error,
    UserModel? currentUser,
    bool? otpSent,
    String? fallbackCode,
    bool clearError = false,
    bool clearUser = false,
    bool clearFallbackCode = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      currentUser: clearUser ? null : (currentUser ?? this.currentUser),
      otpSent: otpSent ?? this.otpSent,
      fallbackCode: clearFallbackCode
          ? null
          : (fallbackCode ?? this.fallbackCode),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Auth Notifier
// ──────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._dataSource, this._storage, this._ref)
    : super(const AuthState());

  final AuthRemoteDataSource _dataSource;
  final SecureStorageService _storage;
  final Ref _ref;

  // ── App açılışında token var mı kontrol et ─────────────────

  /// Token mevcutsa profil çeker ve kullanıcıyı içeri alır.
  /// Token geçersizse storage'ı temizler.
  Future<void> checkAuthStatus() async {
    final hasToken = await _storage.hasToken();
    if (!hasToken) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _dataSource.fetchProfile();
      state = state.copyWith(isLoading: false, currentUser: user);
    } on DioException catch (e) {
      // 401/404 → token geçersiz, temizle
      if (e.response?.statusCode == 401 || e.response?.statusCode == 404) {
        await _storage.clearAll();
      }
      state = state.copyWith(isLoading: false, clearUser: true);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  // ── Telefon ile giriş: OTP gönder ─────────────────────────

  Future<void> loginWithPhone(String phone) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      otpSent: false,
      clearFallbackCode: true,
    );

    try {
      final result = await _dataSource.sendWhatsappOtp(phone);

      final fallback = result['code']?.toString();

      state = state.copyWith(
        isLoading: false,
        otpSent: true,
        fallbackCode: fallback,
      );
    } on DioException catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  // ── Email ile giriş: OTP gönder ───────────────────────────

  Future<void> loginWithEmail(String email) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      otpSent: false,
      clearFallbackCode: true,
    );

    try {
      final result = await _dataSource.sendEmailOtp(email);

      final fallback = result['code']?.toString();

      state = state.copyWith(
        isLoading: false,
        otpSent: true,
        fallbackCode: fallback,
      );
    } on DioException catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  // ── OTP Doğrula ───────────────────────────────────────────

  /// [target] telefon veya email, [isEmail] `true` ise email doğrulama.
  Future<bool> verifyOtp(
    String target,
    String code, {
    bool isEmail = false,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 1. OTP doğrula → token + user al
      final result = isEmail
          ? await _dataSource.verifyEmailOtp(target, code)
          : await _dataSource.verifyWhatsappOtp(target, code);

      // Sunucu hem JWT (token) hem user objesi döndürür.
      // Ancak resolveUser() `Authorization: Token <userId>` bekler,
      // yani userId'yi saklamalıyız.
      final userJson = result['user'] as Map<String, dynamic>?;
      final userId = userJson?['id'] as String?;

      if (userId == null || userId.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          error: 'Sunucudan kullanıcı bilgisi alınamadı.',
        );
        return false;
      }

      // 2. userId'yi token olarak, telefonu da ayrıca kaydet
      await _storage.saveToken(userId);

      final phone =
          userJson?['phone'] as String? ?? userJson?['phoneNumber'] as String?;
      if (phone != null && phone.isNotEmpty) {
        await _storage.savePhone(phone);
      } else if (!isEmail) {
        await _storage.savePhone(target);
      }

      // 3. En güncel profil verisini çek
      final user = await _dataSource.fetchProfile();

      state = state.copyWith(
        isLoading: false,
        currentUser: user,
        clearFallbackCode: true,
      );

      return true;
    } on DioException catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
      return false;
    }
  }

  // ── Profil yenile (harici modüller için) ────────────────

  /// Sunucudan profil verisini tekrar çeker ve state'i günceller.
  /// Profil düzenleme veya avatar yükleme sonrası çağrılır.
  Future<void> refreshProfile() async {
    try {
      final user = await _dataSource.fetchProfile();
      state = state.copyWith(currentUser: user);
    } catch (_) {
      // Sessiz hata — mevcut kullanıcı state'i korunur
    }
  }

  // ── Çıkış ─────────────────────────────────────────────────

  Future<void> logout() async {
    // SSE bağlantısını kapat
    _ref.read(chatProvider.notifier).disconnectSSE();
    await _storage.clearAll();
    state = const AuthState();
  }

  // ─── Yardımcı ─────────────────────────────────────────────

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['error'] != null) {
      return data['error'].toString();
    }
    if (e.type == DioExceptionType.connectionTimeout) {
      return 'Bağlantı zaman aşımına uğradı.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Sunucuya bağlanılamadı. İnternet bağlantınızı kontrol edin.';
    }
    return 'Bir hata oluştu. Lütfen tekrar deneyin.';
  }
}

// ──────────────────────────────────────────────────────────────
// Global Provider
// ──────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(secureStorageProvider),
    ref,
  );
});
