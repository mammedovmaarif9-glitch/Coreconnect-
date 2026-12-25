
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../stickers/sticker_picker.dart';

class MessageInput extends StatefulWidget {
  final ValueChanged<String> onSend;
  final ValueChanged<XFile>? onImageSelected;
  final ValueChanged<XFile>? onVideoSelected;

  const MessageInput({
    super.key,
    required this.onSend,
    this.onImageSelected,
    this.onVideoSelected,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final TextEditingController controller =
      TextEditingController();

  final ImagePicker picker = ImagePicker();

  void send() {
    final text = controller.text.trim();

    if (text.isEmpty) return;

    widget.onSend(text);
    controller.clear();
  }

  Future<void> pickImage() async {
    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
      );

      if (file != null) {
        if (widget.onImageSelected != null) {
          widget.onImageSelected!(file);
        } else {
          widget.onSend('[Şəkil seçildi: ${file.name}]');
        }
      }
    } catch (_) {
      showError('Şəkil seçmək mümkün olmadı.');
    }
  }

  Future<void> pickVideo() async {
    try {
      final file = await picker.pickVideo(
        source: ImageSource.gallery,
      );

      if (file != null) {
        if (widget.onVideoSelected != null) {
          widget.onVideoSelected!(file);
        } else {
          widget.onSend('[Video seçildi: ${file.name}]');
        }
      }
    } catch (_) {
      showError('Video seçmək mümkün olmadı.');
    }
  }

  void showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void openStickerPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StickerPicker(
          onStickerSelected: (sticker) {
            Navigator.pop(sheetContext);
            widget.onSend(sticker);
          },
          onPickImage: () {
            Navigator.pop(sheetContext);
            pickImage();
          },
          onPickVideo: () {
            Navigator.pop(sheetContext);
            pickVideo();
          },
        );
      },
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Color(0xFFE5E7EB),
            ),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Stikerlər və fayllar',
              onPressed: openStickerPicker,
              icon: const Icon(
                Icons.add_circle_outline,
                color: AppTheme.primary,
              ),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                textCapitalization:
                    TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Mesaj yaz...',
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => send(),
              ),
            ),
            const SizedBox(width: 7),
            IconButton(
              tooltip: 'Göndər',
              onPressed: send,
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
