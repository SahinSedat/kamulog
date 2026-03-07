/// Kamulog V2 — Chat mesaj durumu.
enum MessageStatus {
  sent,
  delivered,
  read;

  factory MessageStatus.fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'DELIVERED':
        return MessageStatus.delivered;
      case 'READ':
        return MessageStatus.read;
      default:
        return MessageStatus.sent;
    }
  }

  String get value => name.toUpperCase();
}

/// Kamulog V2 — Chat mesaj modeli.
///
/// Bir sohbetteki tek bir mesajı temsil eder.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final MessageStatus status;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    // Sunucu bazen { message: {...} } wrapper ile döner
    final data =
        json.containsKey('message') && json['message'] is Map<String, dynamic>
        ? json['message'] as Map<String, dynamic>
        : json;

    return ChatMessage(
      id: data['id'] as String? ?? '',
      conversationId: data['conversationId'] as String? ?? '',
      senderId: data['senderId'] as String? ?? '',
      // Sunucu 'text' veya 'content' olarak dönebilir
      content: data['content'] as String? ?? data['text'] as String? ?? '',
      status: MessageStatus.fromString(data['status'] as String?),
      createdAt:
          DateTime.tryParse(data['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversationId': conversationId,
    'senderId': senderId,
    'content': content,
    'status': status.value,
    'createdAt': createdAt.toIso8601String(),
  };

  ChatMessage copyWith({MessageStatus? status}) => ChatMessage(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    content: content,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}
