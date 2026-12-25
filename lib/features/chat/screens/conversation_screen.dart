
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/chat_message.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../../calls/screens/voice_call_screen.dart';
import '../../calls/screens/video_call_screen.dart';
import '../../../services/chat_service.dart';

class ConversationScreen extends StatefulWidget {
  final String contactName;

  const ConversationScreen({
    super.key,
    required this.contactName,
  });

  @override
  State<ConversationScreen> createState() =>
      _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final ChatService chatService = ChatService.instance;

  List<ChatMessage> messages = [];
  bool isLoading = true;

  String get storageKey => 'chat_${widget.contactName}';

  @override
  void initState() {
    super.initState();
    loadChat();
  }

  Future<void> loadChat() async {
    await chatService.loadMessages();

    if (!mounted) return;

    setState(() {
      messages = chatService.messages
          .where((message) => message.senderId == storageKey)
          .toList();
      isLoading = false;
    });
  }

  Future<void> sendMessage(String text) async {
    await chatService.sendMessage(
      senderId: storageKey,
      text: text,
    );

    refreshMessages();
  }

  Future<void> sendMedia(
    XFile file,
    MessageType type,
  ) async {
    try {
      final directory = Directory(
        '${Directory.systemTemp.path}/core_connect_media',
      );

      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final extension = file.name.contains('.')
          ? file.name.split('.').last
          : 'bin';

      final fileName =
          '${DateTime.now().microsecondsSinceEpoch}.$extension';

      final savedFile = await File(file.path).copy(
        '${directory.path}/$fileName',
      );

      await chatService.sendMessage(
        senderId: storageKey,
        text: file.name,
        type: type,
        filePath: savedFile.path,
      );

      refreshMessages();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Media faylını saxlamaq mümkün olmadı.'),
        ),
      );
    }
  }

  void refreshMessages() {
    if (!mounted) return;

    setState(() {
      messages = chatService.messages
          .where((message) => message.senderId == storageKey)
          .toList();
    });
  }

  Future<void> deleteMessage(ChatMessage message) async {
    await chatService.deleteMessage(message.id);

    if (!mounted) return;

    setState(() {
      messages.removeWhere(
        (item) => item.id == message.id,
      );
    });
  }

  void replyToMessage(ChatMessage message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cavab veriləcək: ${message.text}'),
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
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : messages.isEmpty
                    ? const Center(
                        child: Text(
                          'Söhbətə başlamaq üçün mesaj yaz.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];

                          return MessageBubble(
                            message: message,
                            onDelete: () => deleteMessage(message),
                            onReply: () => replyToMessage(message),
                          );
                        },
                      ),
          ),
          MessageInput(
            onSend: sendMessage,
            onImageSelected: (file) {
              sendMedia(file, MessageType.image);
            },
            onVideoSelected: (file) {
              sendMedia(file, MessageType.video);
            },
          ),
        ],
      ),
    );
  }
}
