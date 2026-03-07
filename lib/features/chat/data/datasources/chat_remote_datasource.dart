import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/conversation.dart';

/// Kamulog V2 — Chat uzak veri kaynağı.
///
/// Sohbet listesi, mesajlar ve şikayet API çağrılarını yönetir.
class ChatRemoteDataSource {
  ChatRemoteDataSource({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  // ── 1. Sohbet Listesi ─────────────────────────────────────
  /// `GET /api/chat/conversations`
  Future<List<Conversation>> getConversations(String currentUserId) async {
    final response = await _api.get(ApiEndpoints.chatConversations);

    final data = response.data;
    final List<dynamic> items = data is List
        ? data
        : (data['conversations'] as List? ?? []);

    return items
        .map(
          (e) =>
              Conversation.fromJson(e as Map<String, dynamic>, currentUserId),
        )
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  // ── 2. Mesajları Getir ────────────────────────────────────
  /// `GET /api/chat/conversations/:id/messages`
  Future<List<ChatMessage>> getMessages(String conversationId) async {
    final response = await _api.get(ApiEndpoints.chatMessages(conversationId));

    final data = response.data;
    final List<dynamic> items = data is List
        ? data
        : (data['messages'] as List? ?? []);

    return items
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ── 3. Mesaj Gönder ───────────────────────────────────────
  /// `POST /api/chat/conversations/:id/messages`
  Future<ChatMessage> sendMessage(String conversationId, String content) async {
    final response = await _api.post(
      ApiEndpoints.chatMessages(conversationId),
      data: {'content': content},
    );

    return ChatMessage.fromJson(response.data as Map<String, dynamic>);
  }

  // ── 4. Mesajları Okundu İşaretle ──────────────────────────
  /// `PATCH /api/chat/conversations/:id/read`
  Future<void> markAsRead(
    String conversationId,
    List<String> messageIds,
  ) async {
    try {
      await _api.patch(
        ApiEndpoints.chatMarkRead(conversationId),
        data: {'messageIds': messageIds},
      );
    } catch (_) {
      // Sessizce başarısız ol — kritik değil
    }
  }

  // ── 5. Kullanıcı/Mesaj Şikayet Et ────────────────────────
  /// `POST /api/chat/report`
  Future<void> reportUserOrMessage({
    required String targetUserId,
    required String reason,
    String? messageId,
  }) async {
    await _api.post(
      ApiEndpoints.chatReport,
      data: {
        'targetUserId': targetUserId,
        'reason': reason,
        if (messageId != null) 'messageId': messageId,
      },
    );
  }
}

/// Riverpod provider.
final chatRemoteDataSourceProvider = Provider<ChatRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ChatRemoteDataSource(apiClient: apiClient);
});
