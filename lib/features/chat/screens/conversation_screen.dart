import '../../../services/contact_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../core/theme/app_background.dart';
import '../../../services/chat_service.dart';
import '../models/chat_message.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../../calls/screens/voice_call_screen.dart';
import '../../calls/screens/video_call_screen.dart';
import '../../profile/public_profile_screen.dart';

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
  bool _contactPromptScheduled = false;

  Future<void> _askToAddContactIfNeeded(List<ChatMessage> messages) async {
    if (_contactPromptScheduled ||
        !messages.any((message) => message.senderId == widget.contactUid)) {
      return;
    }

    _contactPromptScheduled = true;
    final prefs = await SharedPreferences.getInstance();
    final key = 'contact_prompted_${widget.contactUid}';

    if (prefs.getBool(key) == true || !mounted) return;

    final uid = chatService.currentUid;
    final contactRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .doc(widget.contactUid);

    final contact = await contactRef.get();
    if (contact.exists) {
      await prefs.setBool(key, true);
      return;
    }

    await prefs.setBool(key, true);
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final add = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Kontaktlara əlavə et?'),
          content: Text(
            '${widget.contactName} sizi ilk dəfə yazıb. '
            'Bu şəxsi kontaktlara əlavə etmək istəyirsiniz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Xeyr'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Bəli'),
            ),
          ],
        ),
      );

      if (add != true || !mounted) return;

      try {
        final profile = await FirebaseFirestore.instance
            .collection('publicProfiles')
            .doc(widget.contactUid)
            .get();

        final publicId = profile.data()?['publicId'] as String?;
        if (publicId == null || publicId.isEmpty) {
          throw Exception('İstifadəçinin public ID-si tapılmadı.');
        }

        await ContactService.instance.addContactByPublicId(publicId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kontakt əlavə edildi.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Kontakt əlavə edilmədi: $e')),
          );
        }
      }
    });
  }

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

  Future<void> sendAudioMessage(String url) async {
    try {
      await chatService.sendMessage(
        senderId: chatService.currentUid,
        contactUid: widget.contactUid,
        text: '',
        type: MessageType.audio,
        fileUrl: url,
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e);
    }
  }

  Future<void> sendImageMessage(XFile file) async {
    try {
      final bytes = await FlutterImageCompress.compressWithFile(
        file.path,
        quality: 65,
        minWidth: 1280,
        minHeight: 1280,
        format: CompressFormat.jpeg,
      );
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Şəkil sıxıla bilmədi.');
      }

      final encoded = base64Encode(bytes);
      if (encoded.length > 700 * 1024) {
        throw Exception('Şəkil çox böyükdür. Daha kiçik şəkil seç.');
      }

      await chatService.sendMessage(
        senderId: chatService.currentUid,
        contactUid: widget.contactUid,
        text: '',
        type: MessageType.image,
        fileUrl: encoded,
      );
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> sendVideoMessage(XFile file) async {
    try {
      final bytes = await File(file.path).readAsBytes();
      final encoded = base64Encode(bytes);

      if (encoded.length > 700 * 1024) {
        throw Exception('Video 700 KB limitini keçir. Daha kiçik video seç.');
      }

      await chatService.sendMessage(
        senderId: chatService.currentUid,
        contactUid: widget.contactUid,
        text: '',
        type: MessageType.video,
        fileUrl: encoded,
      );
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> deleteMessageForMe(ChatMessage message) async {
    try {
      await chatService.deleteMessageForMe(
        contactUid: widget.contactUid,
        messageId: message.id,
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
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF20243B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Text(
          error.toString().replaceFirst('Exception: ', ''),
        ),
      ),
    );
  }

  void replyToMessage(ChatMessage message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF20243B),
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
          contactUid: widget.contactUid,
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
          contactUid: widget.contactUid,
        ),
      ),
    );
  }

  Widget _callButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFF8B5CF6).withValues(alpha: 0.13),
        foregroundColor: const Color(0xFFB69CFF),
      ),
      icon: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.12),
        elevation: 0,
        titleSpacing: 0,
        title: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => PublicProfileScreen(
                  contactUid: widget.contactUid,
                  contactName: widget.contactName,
                ),
              ),
            );
          },
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF9B72F5),
                      Color(0xFF3B70B8),
                    ],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.25),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.contactName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Core Connect',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          _callButton(
            icon: Icons.call_rounded,
            tooltip: 'Səsli zəng',
            onPressed: openVoiceCall,
          ),
          _callButton(
            icon: Icons.videocam_rounded,
            tooltip: 'Video zəng',
            onPressed: openVideoCall,
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: AppBackground(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<ChatMessage>>(
                stream: chatService.watchMessages(widget.contactUid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Mesajları yükləmək mümkün olmadı.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFB69CFF),
                      ),
                    );
                  }

                  final messages = List<ChatMessage>.from(snapshot.data ?? []);
                  messages.sort((a, b) {
                    if (a.isPinned != b.isPinned) {
                      return a.isPinned ? -1 : 1;
                    }
                    return a.createdAt.compareTo(b.createdAt);
                  });
                  _askToAddContactIfNeeded(messages);

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 86,
                            height: 86,
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5CF6)
                                  .withValues(alpha: 0.13),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFB69CFF)
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 37,
                              color: Color(0xFFB69CFF),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Söhbətə başla',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'İlk mesajı göndər.',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 14,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];

                      return MessageBubble(
                        message: message,
                        onDelete: message.isMine
                            ? () => deleteMessage(message)
                            : null,
                        onDeleteForMe: () => deleteMessageForMe(message),
                        onPin: () async {
                          try {
                            await chatService.pinMessage(
                              contactUid: widget.contactUid,
                              messageId: message.id,
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Bərkitmə alınmadı: $e')),
                            );
                          }
                        },
                        onReply: () => replyToMessage(message),
                        onReact: (emoji) async {
                          try {
                            await chatService.setMessageReaction(
                              contactUid: widget.contactUid,
                              messageId: message.id,
                              emoji: emoji,
                            );
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('Reaksiya göndərilmədi: $e')),
                              );
                            }
                          }
                        },
                      );
                    },
                  );
                },
              ),
            ),
            MessageInput(
              onSend: sendMessage,
              onAudioReady: sendAudioMessage,
              onImageSelected: sendImageMessage,
              onVideoSelected: sendVideoMessage,
            ),
          ],
        ),
      ),
    );
  }
}
