import 'package:cloud_firestore/cloud_firestore.dart';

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
  final bool isPinned;
  final String? filePath;
  final String? fileUrl;
  final Map<String, String> reactions;
  final List<String> deletedFor;
  final bool isDeleted;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    this.type = MessageType.text,
    this.isMine = false,
    this.isRead = false,
    this.isPinned = false,
    this.filePath,
    this.fileUrl,
    this.reactions = const {},
    this.deletedFor = const [],
    this.isDeleted = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'senderId': senderId,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
      'type': type.name,
      'isRead': isRead,
      'fileUrl': fileUrl,
      'deletedFor': deletedFor,
      'isDeleted': isDeleted,
    };
  }

  factory ChatMessage.fromFirestore(
    String id,
    Map<String, dynamic> data,
    String currentUid,
  ) {
    final timestamp = data['createdAt'];

    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is DateTime) {
      date = timestamp;
    } else {
      date = DateTime.now();
    }

    return ChatMessage(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: date,
      type: MessageType.values.firstWhere(
        (item) => item.name == data['type'],
        orElse: () => MessageType.text,
      ),
      isMine: data['senderId'] == currentUid,
      isRead: data['isRead'] as bool? ?? false,
      isPinned: data['isPinned'] as bool? ?? false,
      fileUrl: data['fileUrl'] as String?,
      reactions: Map<String, String>.from(
        data['reactions'] is Map ? data['reactions'] : {},
      ),
      deletedFor: List<String>.from(data['deletedFor'] ?? const []),
      isDeleted: data['isDeleted'] == true,
    );
  }
}
