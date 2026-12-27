import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../../calls/screens/voice_call_screen.dart';
import '../../calls/screens/video_call_screen.dart';
import '../../../services/chat_service.dart';

class ConversationScreen extends StatefulWidget {
  final String contactUid;
  final String contactName;

  const ConversationScreen({
    super.key,
    required this.contactUid,
    required this.contactName,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final ChatService chatService = ChatService.instance;

  Future<void> sendMessage(String text) async {
    try {
      await chatService.sendMessage(
        senderId: chatService.currentUid,
        contactUid: widget.contactUid,
        text: text,
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e);
    }
  }

  Future<void> deleteMessage(ChatMessage message) async {
    try {
      await chatService.deleteMessage(
        contactUid: widget.contactUid,
        messageId: message.id,
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error.toString().replaceFirst('Exception: ', ''),
        ),
      ),
    );
  }

  void replyToMessage(ChatMessage message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cavab: ${message.text}'),
      ),
    );
  }

  void openVoiceCall() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VoiceCallScreen(
          contactName: widget.contactName,
        ),
      ),
    );
  }

  void openVideoCall() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoCallScreen(
          contactName: widget.contactName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              child: Icon(Icons.person),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.contactName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Core Connect',
                    style: TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Səsli zəng',
            onPressed: openVoiceCall,
            icon: const Icon(Icons.call_outlined),
          ),
          IconButton(
            tooltip: 'Video zəng',
            onPressed: openVideoCall,
            icon: const Icon(Icons.videocam_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: chatService.watchMessages(widget.contactUid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Mesajları yükləmək mümkün olmadı.'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'Söhbətə başlamaq üçün mesaj yaz.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];

                    return MessageBubble(
                      message: message,
                      onDelete: message.isMine
                          ? () => deleteMessage(message)
                          : null,
                      onReply: () => replyToMessage(message),
                    );
                  },
                );
              },
            ),
          ),
          MessageInput(
            onSend: sendMessage,
            onImageSelected: (_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Media göndərilməsi hələ qoşulmayıb.'),
                ),
              );
            },
            onVideoSelected: (_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Video göndərilməsi hələ qoşulmayıb.'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
