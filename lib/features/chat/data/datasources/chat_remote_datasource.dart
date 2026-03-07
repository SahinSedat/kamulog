import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/conversation.dart';

/// Kamulog V2 — Chat uzak veri kaynağı.
///
/// İKİ ayrı mesajlaşma tablosunu yönetir:
/// 1. Conversations (Danışman mesajları): /api/conversations/*
/// 2. BecayisMessage (İlan mesajları):   /api/becayis/messages
class ChatRemoteDataSource {
  ChatRemoteDataSource({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  // ══════════════════════════════════════════════════════════════
  // 1. Sohbet Listesi (Her iki kaynaktan birleştirilmiş)
  // ══════════════════════════════════════════════════════════════

  Future<List<Conversation>> getConversations(String currentUserId) async {
    final results = <Conversation>[];

    // ── A. Normal sohbetler: GET /api/conversations ──────────
    try {
      final convResp = await _api.get(ApiEndpoints.conversations);
      final convData = convResp.data;
      final List<dynamic> convItems = convData is List
          ? convData
          : (convData['conversations'] as List? ?? []);

      for (final e in convItems) {
        try {
          results.add(
            Conversation.fromJson(e as Map<String, dynamic>, currentUserId),
          );
        } catch (parseErr) {
          debugPrint('[Chat DS] Conversation parse hatası: $parseErr');
        }
      }
      debugPrint('[Chat DS] Normal sohbetler: ${convItems.length}');
    } catch (e) {
      debugPrint('[Chat DS] Normal sohbet listesi hatası: $e');
    }

    // ── B. Becayiş sohbetleri: GET /api/becayis/messages?userId=xxx ──
    try {
      final becResp = await _api.get(
        '${ApiEndpoints.becayisMessages}?userId=$currentUserId',
      );
      final becData = becResp.data;

      // Sunucu { conversations: [...] } döner
      final List<dynamic> becItems = becData is List
          ? becData
          : (becData['conversations'] as List? ?? []);

      for (final e in becItems) {
        try {
          final map = e as Map<String, dynamic>;
          results.add(_becayisToConversation(map, currentUserId));
        } catch (parseErr) {
          debugPrint('[Chat DS] Becayiş parse hatası: $parseErr');
        }
      }
      debugPrint('[Chat DS] Becayiş sohbetler: ${becItems.length}');
    } catch (e) {
      debugPrint('[Chat DS] Becayiş sohbet listesi hatası: $e');
    }

    results.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    debugPrint('[Chat DS] Toplam sohbet: ${results.length}');
    return results;
  }

  /// Sunucunun döndürdüğü becayiş conversation formatını Conversation modeline çevirir.
  ///
  /// Sunucu formatı:
  /// { conversationKey, listingId, listingTitle, otherUser: {id, firstName, lastName, avatarUrl},
  ///   lastMessage, lastMessageAt, lastMessageStatus, unreadCount }
  Conversation _becayisToConversation(
    Map<String, dynamic> json,
    String currentUserId,
  ) {
    final otherUser = json['otherUser'] as Map<String, dynamic>? ?? {};
    final targetName =
        '${otherUser['firstName'] ?? ''} ${otherUser['lastName'] ?? ''}'.trim();

    final listingId = json['listingId'] as String? ?? '';

    return Conversation(
      id: 'bec_${listingId}_${otherUser['id'] ?? ''}',
      targetUser: ChatUser(
        id: otherUser['id'] as String? ?? '',
        name: targetName.isEmpty ? 'Kullanıcı' : targetName,
        avatarUrl: otherUser['avatarUrl'] as String?,
      ),
      lastMessage: json['lastMessage'] as String?,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse(json['lastMessageAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 2. Mesajları Getir (conversationId tipine göre)
  // ══════════════════════════════════════════════════════════════

  /// `bec_` prefix → `/api/becayis/messages/{convKey}?userId=X&otherId=Y&listingId=Z`
  /// Normal → `/api/conversations/:id/messages`
  Future<List<ChatMessage>> getMessages(
    String conversationId, {
    String? currentUserId,
  }) async {
    if (conversationId.startsWith('bec_')) {
      return _getBecayisMessages(conversationId, currentUserId ?? '');
    }
    return _getConversationMessages(conversationId);
  }

  Future<List<ChatMessage>> _getConversationMessages(
    String conversationId,
  ) async {
    try {
      final response = await _api.get(
        ApiEndpoints.conversationMessages(conversationId),
      );
      final data = response.data;
      final List<dynamic> items = data is List
          ? data
          : (data['messages'] as List? ?? []);
      debugPrint('[Chat DS] Normal mesajlar: ${items.length}');
      return items
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Chat DS] Normal mesaj getirme hatası: $e');
      return [];
    }
  }

  Future<List<ChatMessage>> _getBecayisMessages(
    String conversationId,
    String currentUserId,
  ) async {
    try {
      // bec_{listingId}_{targetUserId} formatı
      final parts = conversationId.split('_');
      final listingId = parts.length > 1 ? parts[1] : '';
      final targetUserId = parts.length > 2 ? parts.sublist(2).join('_') : '';

      // GET /api/becayis/messages/{convKey}?userId=X&otherId=Y&listingId=Z
      // convKey olarak conversationId'nin kendisini gönderebiliriz
      final response = await _api.get(
        '${ApiEndpoints.becayisMessages}/$conversationId'
        '?userId=$currentUserId&otherId=$targetUserId&listingId=$listingId',
      );

      final data = response.data;
      final List<dynamic> items = data is List
          ? data
          : (data['messages'] as List? ?? []);
      debugPrint('[Chat DS] Becayiş mesajlar: ${items.length}');
      return items
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Chat DS] Becayiş mesaj getirme hatası: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════
  // 3. Mesaj Gönder (Akıllı Rotalama)
  // ══════════════════════════════════════════════════════════════

  /// `new_` veya `bec_` → Becayiş: `POST /api/becayis/messages`
  ///   Body: { senderId, receiverId, listingId, content }
  /// Normal → `POST /api/conversations/:id/messages`
  ///   Body: { senderId, text }
  Future<ChatMessage> sendMessage(
    String conversationId,
    String content,
    String senderId, {
    String? targetUserId,
    String? listingId,
  }) async {
    final isBecayis =
        conversationId.startsWith('new_') || conversationId.startsWith('bec_');

    try {
      if (isBecayis) {
        String userId = targetUserId ?? '';
        String listing = listingId ?? '';

        if (conversationId.startsWith('bec_')) {
          final parts = conversationId.split('_');
          if (parts.length > 1 && listing.isEmpty) {
            listing = parts[1];
          }
          if (parts.length > 2 && userId.isEmpty) {
            userId = parts.sublist(2).join('_');
          }
        } else {
          if (userId.isEmpty) {
            userId = conversationId.replaceFirst('new_', '');
          }
        }

        final body = {
          'senderId': senderId,
          'receiverId': userId,
          'listingId': listing,
          'content': content,
        };
        debugPrint('[Chat DS] Becayiş POST body: $body');
        final response = await _api.post(
          ApiEndpoints.becayisMessages,
          data: body,
        );
        debugPrint('[Chat DS] Becayiş RESPONSE: ${response.data}');
        return ChatMessage.fromJson(response.data as Map<String, dynamic>);
      } else {
        final body = {'senderId': senderId, 'text': content};
        debugPrint('[Chat DS] Normal POST body: $body');
        final response = await _api.post(
          ApiEndpoints.conversationMessages(conversationId),
          data: body,
        );
        debugPrint('[Chat DS] Normal RESPONSE: ${response.data}');
        return ChatMessage.fromJson(response.data as Map<String, dynamic>);
      }
    } on DioException catch (e) {
      debugPrint(
        'CHAT API HATASI [${e.response?.statusCode}]: ${e.response?.data}',
      );
      final serverData = e.response?.data;
      String errorMsg = 'Mesaj gönderilemedi.';
      if (serverData is Map<String, dynamic>) {
        errorMsg =
            serverData['message']?.toString() ??
            serverData['error']?.toString() ??
            errorMsg;
      }
      throw Exception(errorMsg);
    } catch (e) {
      debugPrint('[Chat DS] Mesaj gönderme hatası: $e');
      rethrow;
    }
  }

  // ══════════════════════════════════════════════════════════════
  // 4. Okundu İşaretle
  // ══════════════════════════════════════════════════════════════

  /// Normal: PATCH /api/conversations/{id}/messages → { userId, status }
  /// Becayiş: PATCH /api/becayis/messages/{convId} → { userId, otherId, listingId, status }
  Future<void> markAsRead(
    String conversationId, {
    String? userId,
    String? otherId,
  }) async {
    if (conversationId.startsWith('new_')) return;

    try {
      if (conversationId.startsWith('bec_')) {
        final parts = conversationId.split('_');
        final listingId = parts.length > 1 ? parts[1] : '';
        final targetId = parts.length > 2 ? parts.sublist(2).join('_') : '';

        await _api.patch(
          '${ApiEndpoints.becayisMessages}/$conversationId',
          data: {
            'userId': userId ?? '',
            'otherId': otherId ?? targetId,
            'listingId': listingId,
            'status': 'READ',
          },
        );
        debugPrint('[Chat DS] Becayiş markAsRead ✅');
      } else {
        await _api.patch(
          ApiEndpoints.conversationMessages(conversationId),
          data: {'userId': userId ?? '', 'status': 'READ'},
        );
        debugPrint('[Chat DS] Normal markAsRead ✅');
      }
    } catch (e) {
      debugPrint('[Chat DS] markAsRead hatası: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════
  // 5. Şikayet
  // ══════════════════════════════════════════════════════════════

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
