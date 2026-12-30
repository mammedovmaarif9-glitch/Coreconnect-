
import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../stickers/sticker_picker.dart';
import '../../../services/voice_message_service.dart';

class MessageInput extends StatefulWidget {
  final ValueChanged<String> onSend;
  final ValueChanged<XFile>? onImageSelected;
  final ValueChanged<XFile>? onVideoSelected;
  final ValueChanged<String>? onAudioReady;

  const MessageInput({
    super.key,
    required this.onSend,
    this.onImageSelected,
    this.onVideoSelected,
    this.onAudioReady,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final TextEditingController controller =
      TextEditingController();

  final ImagePicker picker = ImagePicker();
  bool recording = false;
  bool recordingStarted = false;
  Timer? _recordingTimer;
  int _recordingSeconds = 0;
  String? _pendingAudio;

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


  Future<void> startVoiceRecording() async {
    if (recordingStarted) return;

    try {
      final path =
          '${Directory.systemTemp.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await VoiceMessageService.instance.startRecording(path);
      recordingStarted = true;

      _recordingSeconds = 0;
      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordingSeconds++);
      });
      if (mounted) setState(() => recording = true);
    } catch (e) {
      showError('Səs yazmaq mümkün olmadı: $e');
    }
  }

  Future<void> stopVoiceRecording() async {
    if (!recordingStarted) return;

    recordingStarted = false;
    if (mounted) setState(() => recording = false);

    try {
      final url =
          await VoiceMessageService.instance.stopRecordingAndUpload();

      if (url != null && mounted) {
        if (widget.onAudioReady != null) {
          widget.onAudioReady!(url);
          showError('Səsli mesaj göndərildi.');
        } else {
          showError('Səsli mesaj göndərmə funksiyası qoşulmayıb.');
        }
      }
    } catch (e) {
      showError('Səsli mesaj yüklənmədi: $e');
    }
  }


  Future<void> cancelVoiceRecording() async {
    _recordingTimer?.cancel();
    if (recordingStarted) {
      recordingStarted = false;
      await VoiceMessageService.instance.cancelRecording();
    }
    if (mounted) {
      setState(() {
        recording = false;
        _pendingAudio = null;
        _recordingSeconds = 0;
      });
    }
  }

  void sendVoiceRecording() {
    final audio = _pendingAudio;
    if (audio == null) return;
    if (widget.onAudioReady == null) {
      showError('Səsli mesaj funksiyası qoşulmayıb.');
      return;
    }
    widget.onAudioReady!(audio);
    setState(() {
      _pendingAudio = null;
      _recordingSeconds = 0;
    });
  }

  String get _recordingTime =>
      '${(_recordingSeconds ~/ 60).toString().padLeft(2, '0')}:${(_recordingSeconds % 60).toString().padLeft(2, '0')}';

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
    _recordingTimer?.cancel();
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
              child: recording
                  ? Row(children: [
                      const Icon(Icons.mic, color: Colors.red),
                      const SizedBox(width: 8),
                      Text('Yazılır  $_recordingTime',
                          style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Ləğv et',
                        onPressed: cancelVoiceRecording,
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                      ),
                    ])
                  : _pendingAudio != null
                      ? Row(children: [
                          const Icon(Icons.check_circle_outline, color: Colors.green),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Səs mesajı hazırdır')),
                          IconButton(
                            tooltip: 'Ləğv et',
                            onPressed: cancelVoiceRecording,
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                          ),
                          IconButton(
                            tooltip: 'Səsli mesajı göndər',
                            onPressed: sendVoiceRecording,
                            icon: const Icon(Icons.send, color: AppTheme.primary),
                          ),
                        ])
                      : TextField(
                          controller: controller,
                          style: const TextStyle(color: Color(0xFF172033), fontSize: 15),
                          cursorColor: AppTheme.primary,
                          minLines: 1,
                          maxLines: 5,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: 'Mesaj yaz...',
                            hintStyle: const TextStyle(color: Color(0xFF64748B)),
                            filled: true,
                            fillColor: const Color(0xFFF1F5F9),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: (_) => send(),
                        ),
            ),
            const SizedBox(width: 4),
            if (!recording && _pendingAudio == null)
              GestureDetector(
                onLongPressStart: (_) => startVoiceRecording(),
                onLongPressEnd: (_) => stopVoiceRecording(),
                onLongPressCancel: () => stopVoiceRecording(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.mic_none, color: Colors.white),
                ),
              ),
            const SizedBox(width: 4),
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
