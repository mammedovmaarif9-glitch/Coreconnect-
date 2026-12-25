
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../features/chat/models/chat_message.dart';

class ChatService {
  ChatService._();

  static final ChatService instance = ChatService._();

  static const String _storageKey = 'core_connect_messages';

  final List<ChatMessage> _messages = [];

  bool _isLoaded = false;

  List<ChatMessage> get messages =>
      List.unmodifiable(_messages);

  Future<void> loadMessages() async {
    if (_isLoaded) return;

    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(_storageKey);

    if (savedData != null) {
      try {
        final List<dynamic> decoded = jsonDecode(savedData);

        _messages
          ..clear()
          ..addAll(
            decoded.map(
              (item) => ChatMessage.fromJson(
                Map<String, dynamic>.from(item),
              ),
            ),
          );
      } catch (_) {
        _messages.clear();
      }
    }

    _isLoaded = true;
  }

  Future<void> _saveMessages() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      _messages.map((message) => message.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encoded);
  }

  Future<void> sendMessage({
    required String senderId,
    required String text,
    MessageType type = MessageType.text,
    String? filePath,
  }) async {
    await loadMessages();

    if (text.trim().isEmpty && filePath == null) return;

    final message = ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      senderId: senderId,
      text: text.trim(),
      createdAt: DateTime.now(),
      type: type,
      isMine: true,
      filePath: filePath,
    );

    _messages.add(message);

    await _saveMessages();
  }

  Future<void> deleteMessage(String messageId) async {
    await loadMessages();

    _messages.removeWhere(
      (message) => message.id == messageId,
    );

    await _saveMessages();
  }

  Future<void> clearMessages() async {
    await loadMessages();

    _messages.clear();

    await _saveMessages();
  }
}
