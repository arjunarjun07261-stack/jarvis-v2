enum MessageRole { user, assistant, system, tool }

class ChatMessage {
  final String id;
  final MessageRole role;
  final String text;
  final DateTime timestamp;
  final String? badge;
  final bool isError;
  final bool isStreaming;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.badge,
    this.isError = false,
    this.isStreaming = false,
  });

  ChatMessage copyWith({
    String? text,
    String? badge,
    bool? isError,
    bool? isStreaming,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      text: text ?? this.text,
      timestamp: timestamp,
      badge: badge ?? this.badge,
      isError: isError ?? this.isError,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}
