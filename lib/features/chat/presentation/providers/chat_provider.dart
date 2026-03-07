import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/chat_remote_datasource.dart';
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
  });

  final List<Conversation> conversations;
  final List<ChatMessage> activeMessages;
  final String? activeConversationId;
  final bool isLoading;
  final bool isSending;
  final String? error;

  ChatState copyWith({
    List<Conversation>? conversations,
    List<ChatMessage>? activeMessages,
    String? activeConversationId,
    bool? isLoading,
    bool? isSending,
    String? error,
    bool clearError = false,
  }) => ChatState(
    conversations: conversations ?? this.conversations,
    activeMessages: activeMessages ?? this.activeMessages,
    activeConversationId: activeConversationId ?? this.activeConversationId,
    isLoading: isLoading ?? this.isLoading,
    isSending: isSending ?? this.isSending,
    error: clearError ? null : (error ?? this.error),
  );

  /// Toplam okunmamış mesaj sayısı (badge için).
  int get totalUnread => conversations.fold(0, (sum, c) => sum + c.unreadCount);
}

/// Kamulog V2 — Chat StateNotifier.
///
/// Sohbet listesini ve aktif sohbetin mesajlarını yönetir.
class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier(this._ds, this._ref) : super(const ChatState());

  final ChatRemoteDataSource _ds;
  final Ref _ref;

  String get _currentUserId => _ref.read(authProvider).currentUser?.id ?? '';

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
      final messages = await _ds.getMessages(conversationId);
      state = state.copyWith(activeMessages: messages, isLoading: false);

      // Okunmamış mesajları okundu işaretle
      final unreadIds = messages
          .where(
            (m) =>
                m.senderId != _currentUserId && m.status != MessageStatus.read,
          )
          .map((m) => m.id)
          .toList();
      if (unreadIds.isNotEmpty) {
        await _ds.markAsRead(conversationId, unreadIds);
        // Conversation badge'ini güncelle
        state = state.copyWith(
          conversations: state.conversations.map((c) {
            if (c.id == conversationId) return c.copyWith(unreadCount: 0);
            return c;
          }).toList(),
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ── Mesaj Gönder ──────────────────────────────────────────
  Future<void> sendMessage(String content) async {
    if (state.activeConversationId == null || content.trim().isEmpty) return;

    state = state.copyWith(isSending: true);
    try {
      final msg = await _ds.sendMessage(
        state.activeConversationId!,
        content.trim(),
      );

      // Yeni mesajı listeye ekle
      state = state.copyWith(
        activeMessages: [...state.activeMessages, msg],
        isSending: false,
      );

      // Sohbet listesindeki son mesajı güncelle
      state = state.copyWith(
        conversations: state.conversations.map((c) {
          if (c.id == state.activeConversationId) {
            return c.copyWith(lastMessage: content.trim());
          }
          return c;
        }).toList(),
      );
    } catch (e) {
      state = state.copyWith(
        isSending: false,
        error: e.toString().replaceFirst('Exception: ', ''),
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

  // ── Socket Hazırlık (ileride eklenecek) ────────────────────
  /// Yeni gelen mesajı anında listeye ekler.
  void onNewMessageReceived(ChatMessage message) {
    if (message.conversationId == state.activeConversationId) {
      state = state.copyWith(
        activeMessages: [...state.activeMessages, message],
      );
    }

    // Sohbet listesini güncelle
    state = state.copyWith(
      conversations: state.conversations.map((c) {
        if (c.id == message.conversationId) {
          return c.copyWith(
            lastMessage: message.content,
            unreadCount: message.conversationId != state.activeConversationId
                ? c.unreadCount + 1
                : 0,
          );
        }
        return c;
      }).toList(),
    );
  }

  /// Mesaj durumu güncellemesi (tik değişiklikleri).
  void onMessageStatusUpdated(String messageId, MessageStatus newStatus) {
    state = state.copyWith(
      activeMessages: state.activeMessages.map((m) {
        if (m.id == messageId) return m.copyWith(status: newStatus);
        return m;
      }).toList(),
    );
  }

  void clearError() => state = state.copyWith(clearError: true);
}

/// Riverpod provider.
final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final ds = ref.watch(chatRemoteDataSourceProvider);
  return ChatNotifier(ds, ref);
});
