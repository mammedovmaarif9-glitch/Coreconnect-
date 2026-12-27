import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../models/chat_message.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onDelete;
  final VoidCallback? onReply;

  const MessageBubble({
    super.key,
    required this.message,
    this.onDelete,
    this.onReply,
  });

  static const String creatorUid = 'WgsxOIvoXdXXFSNbjiwakxhVlHK2';

  bool get isCreatorMessage => message.senderId == creatorUid;

  void showMessageOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.reply),
                title: const Text('Cavab ver'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onReply?.call();
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('Mətni kopyala'),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: message.text),
                  );

                  if (sheetContext.mounted) {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mətn kopyalandı.'),
                      ),
                    );
                  }
                },
              ),
              if (message.isMine)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                  title: const Text(
                    'Mesajı sil',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    onDelete?.call();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget buildMedia() {
    final path = message.filePath;

    if (path == null || path.isEmpty) {
      return const Text('Media faylı tapılmadı.');
    }

    final file = File(path);

    if (message.type == MessageType.image) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          file,
          width: 220,
          height: 220,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            return const SizedBox(
              width: 220,
              height: 100,
              child: Center(
                child: Text('Şəkil açıla bilmədi.'),
              ),
            );
          },
        ),
      );
    }

    if (message.type == MessageType.video) {
      return SizedBox(
        width: 220,
        height: 100,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.videocam,
              size: 35,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Text(message.text);
  }

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine;

    final isMedia =
        message.type == MessageType.image || message.type == MessageType.video;

    return GestureDetector(
      onLongPress: () => showMessageOptions(context),
      child: Align(
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          margin: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: isMine ? AppTheme.primary : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(17),
              topRight: const Radius.circular(17),
              bottomLeft: Radius.circular(isMine ? 17 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 17),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (isCreatorMessage)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.verified,
                        size: 14,
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'CREATOR',
                        style: TextStyle(
                          color: isMine ? Colors.white : AppTheme.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              if (isMedia)
                buildMedia()
              else
                Text(
                  message.text,
                  style: TextStyle(
                    color: isMine ? Colors.white : AppTheme.textPrimary,
                    fontSize: 15,
                  ),
                ),
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: isMine ? Colors.white70 : AppTheme.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      message.isRead ? Icons.done_all : Icons.done,
                      size: 14,
                      color: Colors.white70,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
