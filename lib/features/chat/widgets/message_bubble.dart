import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_theme.dart';
import '../models/chat_message.dart';

class MessageBubble extends StatefulWidget {
  final ChatMessage message;
  final VoidCallback? onDelete;
  final VoidCallback? onReply;

  const MessageBubble({
    super.key,
    required this.message,
    this.onDelete,
    this.onReply,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  late final AudioPlayer _audioPlayer;
  bool _loading = false;

  ChatMessage get message => widget.message;

  static const String creatorUid = 'WgsxOIvoXdXXFSNbjiwakxhVlHK2';

  bool get isCreatorMessage => message.senderId == creatorUid;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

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
                  widget.onReply?.call();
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
                    widget.onDelete?.call();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> toggleAudio() async {
    final audioData = message.fileUrl;
    if (audioData == null || audioData.isEmpty || _loading) return;

    try {
      if (_audioPlayer.playing) {
        await _audioPlayer.pause();
        return;
      }

      if (_audioPlayer.processingState == ProcessingState.idle) {
        setState(() => _loading = true);

        final bytes = base64Decode(audioData);
        final file = File(
          '${Directory.systemTemp.path}/cc_audio_${message.id}.m4a',
        );

        await file.writeAsBytes(bytes, flush: true);
        await _audioPlayer.setFilePath(file.path);

        if (mounted) setState(() => _loading = false);
      }

      if (_audioPlayer.processingState == ProcessingState.completed) {
        await _audioPlayer.seek(Duration.zero);
      }

      await _audioPlayer.play();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Audio açıla bilmədi: $e')),
      );
    }
  }

  Widget buildAudio(bool isMine) {
    final foreground = isMine ? Colors.white : AppTheme.textPrimary;

    return SizedBox(
      width: 215,
      child: Row(
        children: [
          IconButton(
            onPressed: toggleAudio,
            icon: _loading
                ? SizedBox(
                    width: 23,
                    height: 23,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  )
                : StreamBuilder<bool>(
                    stream: _audioPlayer.playingStream,
                    initialData: _audioPlayer.playing,
                    builder: (context, snapshot) => Icon(
                      snapshot.data == true
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill,
                      size: 38,
                      color: foreground,
                    ),
                  ),
          ),
          Expanded(
            child: StreamBuilder<Duration>(
              stream: _audioPlayer.positionStream,
              builder: (context, snapshot) {
                final position = snapshot.data ?? Duration.zero;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StreamBuilder<Duration?>(
                      stream: _audioPlayer.durationStream,
                      builder: (context, durationSnapshot) {
                        final duration = durationSnapshot.data ?? Duration.zero;
                        final total = duration.inMilliseconds;
                        final current = position.inMilliseconds;

                        return SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 5,
                            ),
                            overlayShape: SliderComponentShape.noOverlay,
                            activeTrackColor: foreground,
                            inactiveTrackColor: foreground.withValues(
                              alpha: 0.3,
                            ),
                            thumbColor: foreground,
                          ),
                          child: Slider(
                            min: 0,
                            max: total > 0 ? total.toDouble() : 1,
                            value: total > 0
                                ? current.clamp(0, total).toDouble()
                                : 0,
                            onChanged: total > 0
                                ? (value) {
                                    _audioPlayer.seek(
                                      Duration(
                                        milliseconds: value.round(),
                                      ),
                                    );
                                  }
                                : null,
                          ),
                        );
                      },
                    ),
                    Text(
                      '${position.inMinutes}:${(position.inSeconds % 60).toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: foreground,
                        fontSize: 11,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMedia(bool isMine) {
    final url = message.fileUrl;
    final path = message.filePath;

    if (message.type == MessageType.audio) {
      return buildAudio(isMine);
    }

    if (message.type == MessageType.image) {
      if (url != null && url.isNotEmpty) {
        try {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              base64Decode(url),
              width: 220,
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Text('Şəkil açıla bilmədi.'),
            ),
          );
        } catch (_) {
          return const Text('Şəkil açıla bilmədi.');
        }
      }

      if (path != null && path.isNotEmpty) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(path),
            width: 220,
            height: 220,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Text('Şəkil açıla bilmədi.'),
          ),
        );
      }
    }

    if (message.type == MessageType.video) {
      if (url == null || url.isEmpty) {
        return const Text('Video mövcud deyil.');
      }
      return _Base64VideoPlayer(
        key: ValueKey(message.id),
        encodedVideo: url,
      );
    }

    return Text(message.text);
  }

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine;
    final isMedia = message.type == MessageType.image ||
        message.type == MessageType.video ||
        message.type == MessageType.audio;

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
                buildMedia(isMine)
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

class _Base64VideoPlayer extends StatefulWidget {
  final String encodedVideo;

  const _Base64VideoPlayer({
    super.key,
    required this.encodedVideo,
  });

  @override
  State<_Base64VideoPlayer> createState() => _Base64VideoPlayerState();
}

class _Base64VideoPlayerState extends State<_Base64VideoPlayer> {
  VideoPlayerController? _controller;
  bool _loading = true;
  String? _error;
  File? _videoFile;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final bytes = base64Decode(widget.encodedVideo);
      final file = File(
        '${Directory.systemTemp.path}/cc_video_${DateTime.now().microsecondsSinceEpoch}.mp4',
      );
      await file.writeAsBytes(bytes, flush: true);
      _videoFile = file;

      final controller = VideoPlayerController.file(file);
      _controller = controller;
      await controller.initialize();

      if (!mounted) return;
      setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Video açıla bilmədi.';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    final file = _videoFile;
    if (file != null) {
      file.delete().catchError((_) => file);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        width: 220,
        height: 150,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final controller = _controller;
    if (_error != null ||
        controller == null ||
        !controller.value.isInitialized) {
      return Text(_error ?? 'Video açıla bilmədi.');
    }

    return SizedBox(
      width: 220,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: Stack(
              alignment: Alignment.center,
              children: [
                VideoPlayer(controller),
                ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: controller,
                  builder: (context, value, child) {
                    return IconButton(
                      iconSize: 48,
                      color: Colors.white,
                      onPressed: () {
                        if (value.isPlaying) {
                          controller.pause();
                        } else {
                          controller.play();
                        }
                      },
                      icon: Icon(
                        value.isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_fill,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          VideoProgressIndicator(
            controller,
            allowScrubbing: true,
            padding: const EdgeInsets.symmetric(vertical: 6),
          ),
        ],
      ),
    );
  }
}
