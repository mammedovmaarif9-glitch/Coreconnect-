
enum MessageType {
  text,
  image,
  audio,
  video,
  sticker,
  file,
}

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;
  final MessageType type;
  final bool isMine;
  final bool isRead;
  final String? filePath;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    this.type = MessageType.text,
    this.isMine = false,
    this.isRead = false,
    this.filePath,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'text': text,
      'createdAt': createdAt.toIso8601String(),
      'type': type.name,
      'isMine': isMine,
      'isRead': isRead,
      'filePath': filePath,
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      senderId: json['senderId'] as String,
      text: json['text'] as String,
      createdAt: DateTime.parse(
        json['createdAt'] as String,
      ),
      type: MessageType.values.firstWhere(
        (item) => item.name == json['type'],
        orElse: () => MessageType.text,
      ),
      isMine: json['isMine'] as bool? ?? false,
      isRead: json['isRead'] as bool? ?? false,
      filePath: json['filePath'] as String?,
    );
  }
}
