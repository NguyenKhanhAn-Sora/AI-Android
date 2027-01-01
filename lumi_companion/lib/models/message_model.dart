enum MessageType { user, assistant, system }

class Message {
  final String content;
  final MessageType type;
  final DateTime timestamp;

  Message({
    required this.content,
    required this.type,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  bool get isUser => type == MessageType.user;
  bool get isAssistant => type == MessageType.assistant;
}
