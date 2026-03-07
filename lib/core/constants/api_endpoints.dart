/// Kamulog V2 — API Endpoint sabitleri.
///
/// Blueprint'teki Next.js route yapısıyla 1:1 eşleşir.
/// Sunucu tarafında HİÇBİR değişiklik yapılmaz.
abstract final class ApiEndpoints {
  // ─── Base URL ──────────────────────────────────────────────
  /// Production sunucu adresi.
  static const String baseUrl = 'https://kamulog.net';

  // ─── Auth Modülü ───────────────────────────────────────────
  static const String authWhatsapp = '/api/auth/user/whatsapp';
  static const String authEmail = '/api/auth/user/email';
  static const String authOtp = '/api/auth/otp';
  static const String userProfile = '/api/auth/user/profile';
  static const String userProfileImage = '/api/auth/user/profile-image';
  static const String userChangeEmail = '/api/auth/user/change-email';
  static const String userUpdatePhone = '/api/auth/user/update-phone';

  // ─── Becayiş Modülü ───────────────────────────────────────
  static const String publicBecayis = '/api/public/becayis';
  static const String becayis = '/api/becayis';

  /// Dinamik endpoint'ler için yardımcı.
  static String becayisDetail(String id) => '/api/becayis/$id';
  static String becayisBoost(String id) => '/api/becayis/$id/boost';
  static String becayisReport(String id) => '/api/becayis/$id/report';
  static String becayisView(String id) => '/api/becayis/$id/view';
  static String becayisApprove(String id) => '/api/becayis/$id/approve';

  static const String becayisFavorites = '/api/becayis/favorites';
  static const String becayisMessages = '/api/becayis/messages';

  // ─── Kullanıcı Modülü ──────────────────────────────────────
  static String userUpdate(String id) => '/api/users/$id';

  // ─── Ortak Modüller ────────────────────────────────────────
  static const String institutions = '/api/institutions';
  static const String notifications = '/api/notifications';
  static const String subscriptionPlans = '/api/subscriptions/plans';

  // ─── Chat / Conversations Modülü ───────────────────────────
  static const String conversations = '/api/conversations';
  static String conversationMessages(String convId) =>
      '/api/conversations/$convId/messages';
  static const String chatReport = '/api/report';

  // ─── SSE (Gerçek Zamanlı) ─────────────────────────────────
  static const String messagesStream = '/api/messages/stream';
}
