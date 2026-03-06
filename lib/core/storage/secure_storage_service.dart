import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kamulog V2 — Güvenli yerel depolama servisi.
///
/// [FlutterSecureStorage] üzerine ince bir katman.
/// Kullanıcı token'ı (userId) ve telefon numarasını AES-256 ile saklar.
class SecureStorageService {
  SecureStorageService()
    : _storage = const FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
        iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
      );

  final FlutterSecureStorage _storage;

  // ─── Anahtar sabitleri ──────────────────────────────────────
  static const _keyToken = 'kamulog_user_token';
  static const _keyPhone = 'kamulog_user_phone';

  // ─── Token (userId) ─────────────────────────────────────────

  /// Kullanıcı token'ını (userId) kaydeder.
  Future<void> saveToken(String token) =>
      _storage.write(key: _keyToken, value: token);

  /// Kayıtlı token'ı okur. Yoksa `null` döner.
  Future<String?> getToken() => _storage.read(key: _keyToken);

  /// Token'ı siler (çıkış işlemi).
  Future<void> deleteToken() => _storage.delete(key: _keyToken);

  // ─── Telefon Numarası ───────────────────────────────────────

  /// Kullanıcının telefon numarasını kaydeder.
  Future<void> savePhone(String phone) =>
      _storage.write(key: _keyPhone, value: phone);

  /// Kayıtlı telefon numarasını okur.
  Future<String?> getPhone() => _storage.read(key: _keyPhone);

  /// Telefon numarasını siler.
  Future<void> deletePhone() => _storage.delete(key: _keyPhone);

  // ─── Toplu İşlemler ─────────────────────────────────────────

  /// Tüm oturum bilgilerini temizler (logout).
  Future<void> clearAll() async {
    await deleteToken();
    await deletePhone();
  }

  /// Token var mı kontrol eder.
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
