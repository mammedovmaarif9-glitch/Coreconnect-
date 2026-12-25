
import 'package:flutter/material.dart';

class StickerPicker extends StatelessWidget {
  final ValueChanged<String> onStickerSelected;
  final VoidCallback? onPickImage;
  final VoidCallback? onPickVideo;

  const StickerPicker({
    super.key,
    required this.onStickerSelected,
    this.onPickImage,
    this.onPickVideo,
  });

  static const List<String> stickers = [
    '😀', '😂', '🥰', '😍',
    '😎', '😭', '😡', '🤔',
    '👍', '👎', '❤️', '🔥',
    '🎉', '👏', '🙏', '💯',
    '🤣', '😊', '😴', '🤩',
    '🥳', '🤗', '😇', '💖',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Stikerlər və fayllar',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickImage,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Şəkil seç'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickVideo,
                  icon: const Icon(Icons.video_library_outlined),
                  label: const Text('Video seç'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: stickers.length,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final sticker = stickers[index];

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onStickerSelected(sticker),
                child: Center(
                  child: Text(
                    sticker,
                    style: const TextStyle(fontSize: 34),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
