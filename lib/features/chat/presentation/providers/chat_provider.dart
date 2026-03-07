import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/chat_remote_datasource.dart';
import '../../data/services/sse_service.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/conversation.dart';

/// Kamulog V2 — Chat durumu.
class ChatState {
  const ChatState({
    this.conversations = const [],
    this.activeMessages = const [],
    this.activeConversationId,
    this.isLoading = false,
    this.isSending = false,
    this.error,
    this.sseConnected = false,
  });

  final List<Conversation> conversations;
  final List<ChatMessage> activeMessages;
  final String? activeConversationId;
  final bool isLoading;
  final bool isSending;
  final String? error;
  final bool sseConnected;

  ChatState copyWith({
    List<Conversation>? conversations,
    List<ChatMessage>? activeMessages,
    String? activeConversationId,
    bool? isLoading,
    bool? isSending,
    String? error,
    bool clearError = false,
    bool? sseConnected,
  }) => ChatState(
    conversations: conversations ?? this.conversations,
    activeMessages: activeMessages ?? this.activeMessages,
    activeConversationId: activeConversationId ?? this.activeConversationId,
    isLoading: isLoading ?? this.isLoading,
    isSending: isSending ?? this.isSending,
    error: clearError ? null : (error ?? this.error),
    sseConnected: sseConnected ?? this.sseConnected,
  );

  /// Toplam okunmamış mesaj sayısı (badge için).
  int get totalUnread => conversations.fold(0, (sum, c) => sum + c.unreadCount);
}

/// Kamulog V2 — Chat StateNotifier.
///
/// Sohbet listesini ve aktif sohbetin mesajlarını yönetir.
/// SSE stream'i dinleyerek gerçek zamanlı güncellemeler alır.
class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier(this._ds, this._sse, this._ref) : super(const ChatState());

  final ChatRemoteDataSource _ds;
  final SseService _sse;
  final Ref _ref;

  StreamSubscription<SseEvent>? _sseSub;
  String? _listingId;

  String get _currentUserId => _ref.read(authProvider).currentUser?.id ?? '';

  /// Becayış mesajları için listing ID'yi ayarla.
  void setListingId(String? id) => _listingId = id;

  // ══════════════════════════════════════════════════════════════
  // SSE Yaşam Döngüsü
  // ══════════════════════════════════════════════════════════════

  /// Kullanıcı giriş yaptığında çağrılır — SSE bağlantısını başlatır.
  Future<void> connectSSE() async {
    await _sse.connect(userId: _currentUserId);
    state = state.copyWith(sseConnected: true);

    _sseSub?.cancel();
    _sseSub = _sse.events.listen(_handleSseEvent);
    debugPrint('[Chat] SSE dinleniyor 🎧');
  }

  /// Kullanıcı çıkış yaptığında çağrılır — SSE bağlantısını kapatır.
  void disconnectSSE() {
    _sseSub?.cancel();
    _sseSub = null;
    _sse.disconnect();
    state = const ChatState(); // State'i sıfırla
    debugPrint('[Chat] SSE kapatıldı 🔌');
  }

  void _handleSseEvent(SseEvent event) {
    switch (event.type) {
      case 'new_message':
        _onNewMessage(event.data);
        break;
      case 'message_delivered':
        _onMessageDelivered(event.data);
        break;
      case 'message_read':
        _onMessageRead(event.data);
        break;
      default:
        debugPrint('[Chat] Bilinmeyen SSE event: ${event.type}');
    }
  }

  // ── SSE: Yeni Mesaj ────────────────────────────────────────
  void _onNewMessage(Map<String, dynamic> data) {
    final message = ChatMessage.fromJson(data);

    // Sunucu becayiş için "becayis_{listingId}" formatı gönderiyor,
    // ama biz "bec_{listingId}_{userId}" formatı kullanıyoruz.
    bool isActiveChat = message.conversationId == state.activeConversationId;
    if (!isActiveChat && state.activeConversationId != null) {
      final activeId = state.activeConversationId!;
      final sseConvId = message.conversationId;
      if (activeId.startsWith('bec_') && sseConvId.startsWith('becayis_')) {
        final activeListing = activeId.split('_').length > 1
            ? activeId.split('_')[1]
            : '';
        final sseListing = sseConvId.replaceFirst('becayis_', '');
        isActiveChat = activeListing == sseListing;
      }
    }

    // Aktif sohbetteyse mesajı listeye ekle
    if (isActiveChat) {
      // Aynı mesajı tekrar ekleme (kendi gönderdiğimiz mesaj zaten var)
      final alreadyExists = state.activeMessages.any((m) => m.id == message.id);
      if (!alreadyExists) {
        state = state.copyWith(
          activeMessages: [...state.activeMessages, message],
        );
      }

      // Otomatik okundu işaretle
      if (message.senderId != _currentUserId) {
        _ds.markAsRead(state.activeConversationId!, userId: _currentUserId);
      }
    }

    // Sohbet listesini güncelle
    state = state.copyWith(
      conversations: state.conversations.map((c) {
        bool matches = c.id == message.conversationId;
        if (!matches &&
            c.id.startsWith('bec_') &&
            message.conversationId.startsWith('becayis_')) {
          final cListing = c.id.split('_').length > 1 ? c.id.split('_')[1] : '';
          final mListing = message.conversationId.replaceFirst('becayis_', '');
          matches = cListing == mListing;
        }
        if (matches) {
          return c.copyWith(
            lastMessage: message.content,
            unreadCount: !isActiveChat ? c.unreadCount + 1 : 0,
          );
        }
        return c;
      }).toList(),
    );
  }

  // ── SSE: Mesaj İletildi ────────────────────────────────────
  void _onMessageDelivered(Map<String, dynamic> data) {
    final messageId = data['messageId'] as String? ?? '';
    if (messageId.isEmpty) return;

    state = state.copyWith(
      activeMessages: state.activeMessages.map((m) {
        if (m.id == messageId) {
          return m.copyWith(status: MessageStatus.delivered);
        }
        return m;
      }).toList(),
    );
  }

  // ── SSE: Mesaj Okundu ──────────────────────────────────────
  void _onMessageRead(Map<String, dynamic> data) {
    final conversationId = data['conversationId'] as String?;
    final messageId = data['messageId'] as String?;

    if (messageId != null) {
      // Tek mesaj okundu
      state = state.copyWith(
        activeMessages: state.activeMessages.map((m) {
          if (m.id == messageId) return m.copyWith(status: MessageStatus.read);
          return m;
        }).toList(),
      );
    } else if (conversationId != null &&
        conversationId == state.activeConversationId) {
      // Tüm sohbet okundu → tüm gönderdiğim mesajları READ yap
      state = state.copyWith(
        activeMessages: state.activeMessages.map((m) {
          if (m.senderId == _currentUserId && m.status != MessageStatus.read) {
            return m.copyWith(status: MessageStatus.read);
          }
          return m;
        }).toList(),
      );
    }
  }

  // ══════════════════════════════════════════════════════════════
  // API Çağrıları
  // ══════════════════════════════════════════════════════════════

  // ── Sohbet Listesi ────────────────────────────────────────
  Future<void> loadConversations() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _ds.getConversations(_currentUserId);
      state = state.copyWith(conversations: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ── Mesajları Yükle ───────────────────────────────────────
  Future<void> loadMessages(String conversationId) async {
    state = state.copyWith(
      activeConversationId: conversationId,
      isLoading: true,
      clearError: true,
    );
    try {
      final messages = await _ds.getMessages(
        conversationId,
        currentUserId: _currentUserId,
      );
      state = state.copyWith(activeMessages: messages, isLoading: false);

      // Karşı tarafın mesajlarını okundu bildir → tikler MAVİ olsun
      await _ds.markAsRead(conversationId, userId: _currentUserId);

      // Conversation badge'ini sıfırla
      state = state.copyWith(
        conversations: state.conversations.map((c) {
          if (c.id == conversationId) return c.copyWith(unreadCount: 0);
          return c;
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ── Mesaj Gönder (Optimistic UI) ────────────────────────────
  Future<void> sendMessage(String content) async {
    if (state.activeConversationId == null || content.trim().isEmpty) return;

    final trimmed = content.trim();
    final convId = state.activeConversationId!;

    // 1️⃣ Optimistic Update — anında göster (tek gri tik ✓)
    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final optimisticMsg = ChatMessage(
      id: tempId,
      conversationId: convId,
      senderId: _currentUserId,
      content: trimmed,
      status: MessageStatus.sent,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      activeMessages: [...state.activeMessages, optimisticMsg],
      isSending: true,
    );

    // 2️⃣ API çağrısı
    try {
      final realMsg = await _ds.sendMessage(
        convId,
        trimmed,
        _currentUserId,
        listingId: _listingId,
      );

      // 3️⃣ Geçici mesajı gerçek mesajla değiştir
      state = state.copyWith(
        activeMessages: state.activeMessages.map((m) {
          if (m.id == tempId) return realMsg;
          return m;
        }).toList(),
        isSending: false,
      );

      // Becayiş sohbeti ise, gerçek conversationId'ye güncelle
      if (convId.startsWith('new_')) {
        // new_{userId} → bec_{listingId}_{userId} formatına çevir
        final userId = convId.replaceFirst('new_', '');
        final newConvId = _listingId != null && _listingId!.isNotEmpty
            ? 'bec_${_listingId}_$userId'
            : (realMsg.conversationId.isNotEmpty
                  ? realMsg.conversationId
                  : convId);
        state = state.copyWith(activeConversationId: newConvId);
      }

      // Sohbet listesindeki son mesajı güncelle
      state = state.copyWith(
        conversations: state.conversations.map((c) {
          if (c.id == state.activeConversationId) {
            return c.copyWith(lastMessage: trimmed);
          }
          return c;
        }).toList(),
      );
    } catch (e) {
      // 4️⃣ Hata — geçici mesajı sil ve bildiri göster
      debugPrint('❌ Chat Gönderme Hatası: $e');

      state = state.copyWith(
        activeMessages: state.activeMessages
            .where((m) => m.id != tempId)
            .toList(),
        isSending: false,
        error: 'Mesaj gönderilemedi. Lütfen tekrar deneyin.',
      );
    }
  }

  // ── Şikayet Et ────────────────────────────────────────────
  Future<bool> report(
    String targetUserId,
    String reason, {
    String? messageId,
  }) async {
    try {
      await _ds.reportUserOrMessage(
        targetUserId: targetUserId,
        reason: reason,
        messageId: messageId,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  void clearError() => state = state.copyWith(clearError: true);

  @override
  void dispose() {
    _sseSub?.cancel();
    super.dispose();
  }
}

/// Riverpod provider.
final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final ds = ref.watch(chatRemoteDataSourceProvider);
  final sse = ref.watch(sseServiceProvider);
  return ChatNotifier(ds, sse, ref);
});
