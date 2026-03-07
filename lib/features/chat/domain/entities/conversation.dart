/// Kamulog V2 — Sohbet karşı taraf bilgisi.
class ChatUser {
  const ChatUser({required this.id, required this.name, this.avatarUrl});

  final String id;
  final String name;
  final String? avatarUrl;

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: json['id'] as String? ?? '',
      name:
          json['name'] as String? ??
          '${json['firstName'] ?? ''} ${json['lastName'] ?? ''}'.trim(),
      avatarUrl: json['avatarUrl'] as String? ?? json['image'] as String?,
    );
  }
}

/// Kamulog V2 — Sohbet modeli.
///
/// Bir kullanıcıyla yapılan sohbetin özeti.
class Conversation {
  const Conversation({
    required this.id,
    required this.targetUser,
    this.lastMessage,
    this.unreadCount = 0,
    required this.updatedAt,
  });

  final String id;
  final ChatUser targetUser;
  final String? lastMessage;
  final int unreadCount;
  final DateTime updatedAt;

  factory Conversation.fromJson(
    Map<String, dynamic> json,
    String currentUserId,
  ) {
    // Karşı tarafı bul
    final participants = json['participants'] as List<dynamic>? ?? [];
    Map<String, dynamic>? targetData;
    for (final p in participants) {
      final pMap = p as Map<String, dynamic>;
      // participant.user veya doğrudan participant
      final userData = pMap['user'] as Map<String, dynamic>? ?? pMap;
      if (userData['id'] != currentUserId) {
        targetData = userData;
        break;
      }
    }

    targetData ??= {'id': '', 'name': 'Bilinmeyen'};

    return Conversation(
      id: json['id'] as String? ?? '',
      targetUser: ChatUser.fromJson(targetData),
      lastMessage: json['lastMessage'] as String?,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Conversation copyWith({int? unreadCount, String? lastMessage}) =>
      Conversation(
        id: id,
        targetUser: targetUser,
        lastMessage: lastMessage ?? this.lastMessage,
        unreadCount: unreadCount ?? this.unreadCount,
        updatedAt: updatedAt,
      );
}
