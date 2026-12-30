import 'dart:async';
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
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onReply;
  final ValueChanged<String>? onReact;
  final VoidCallback? onPin;

  const MessageBubble({
    super.key,
    required this.message,
    this.onDelete,
    this.onDeleteForMe,
    this.onReply,
    this.onReact,
    this.onPin,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _SharedVoicePlayback {
  static final AudioPlayer player = AudioPlayer();

  static final ValueNotifier<String?> activeMessageId =
      ValueNotifier<String?>(null);

  static Future<void> _queue = Future<void>.value();

  static Future<void> run(Future<void> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.catchError((Object error) {
      debugPrint('Audio queue error: $error');
    });
    return result;
  }
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _loading = false;
  ChatMessage get message => widget.message;

  static const String creatorUid = 'WgsxOIvoXdXXFSNbjiwakxhVlHK2';

  bool get isCreatorMessage => message.senderId == creatorUid;

  void showMessageOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['👍', '❤️', '😂', '😮', '😢', '🔥'].map((emoji) {
                    return InkWell(
                      onTap: () {
                        Navigator.pop(sheetContext);
                        widget.onReact?.call(emoji);
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child:
                            Text(emoji, style: const TextStyle(fontSize: 25)),
                      ),
                    );
                  }).toList(),
                ),
              ),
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
              if (widget.onPin != null)
                ListTile(
                  leading: Icon(
                    message.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    color: const Color(0xFF8B5CF6),
                  ),
                  title: Text(
                    message.isPinned ? 'Bərkitməni ləğv et' : 'Mesajı bərkit',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    widget.onPin?.call();
                  },
                ),
              if (widget.onDeleteForMe != null)
                ListTile(
                  leading: const Icon(Icons.visibility_off_outlined),
                  title: const Text('Yalnız məndən sil'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    widget.onDeleteForMe?.call();
                  },
                ),
              if (message.isMine && widget.onDelete != null)
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_outlined,
                    color: Colors.red,
                  ),
                  title: const Text(
                    'Hamı üçün sil',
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

    setState(() => _loading = true);

    try {
      await _SharedVoicePlayback.run(() async {
        final player = _SharedVoicePlayback.player;
        final activeId = _SharedVoicePlayback.activeMessageId.value;

        // Eyni mesajdırsa, pause/resume et.
        if (activeId == message.id) {
          if (player.playing) {
            await player.pause();
            return;
          }

          if (player.processingState == ProcessingState.completed) {
            await player.seek(Duration.zero);
          }

          unawaited(
            player.play().catchError((Object error) {
              debugPrint('Audio playback error: $error');
            }),
          );
          return;
        }

        // Başqa mesaj səslənirsə, əvvəlcə dayandır.
        await player.stop();

        final bytes = base64Decode(audioData);
        final file = File(
          '${Directory.systemTemp.path}/cc_audio_${message.id}.m4a',
        );

        await file.writeAsBytes(bytes, flush: true);
        await player.setFilePath(file.path);

        _SharedVoicePlayback.activeMessageId.value = message.id;

        unawaited(
          player.play().catchError((Object error) {
            debugPrint('Audio playback error: $error');
          }),
        );
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Audio açıla bilmədi: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget buildAudio(bool isMine) {
    final foreground = isMine ? Colors.white : AppTheme.textPrimary;
    final player = _SharedVoicePlayback.player;

    return ValueListenableBuilder<String?>(
      valueListenable: _SharedVoicePlayback.activeMessageId,
      builder: (context, activeId, _) {
        final isActive = activeId == message.id;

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
                        stream: player.playingStream,
                        initialData: player.playing,
                        builder: (context, snapshot) {
                          final playing = isActive && snapshot.data == true;

                          return Icon(
                            playing
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_fill,
                            size: 38,
                            color: foreground,
                          );
                        },
                      ),
              ),
              Expanded(
                child: StreamBuilder<Duration>(
                  stream: player.positionStream,
                  builder: (context, snapshot) {
                    final position = isActive
                        ? snapshot.data ?? Duration.zero
                        : Duration.zero;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StreamBuilder<Duration?>(
                          stream: player.durationStream,
                          builder: (context, durationSnapshot) {
                            final duration = isActive
                                ? durationSnapshot.data ?? Duration.zero
                                : Duration.zero;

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
                                inactiveTrackColor:
                                    foreground.withValues(alpha: 0.3),
                                thumbColor: foreground,
                              ),
                              child: Slider(
                                min: 0,
                                max: total > 0 ? total.toDouble() : 1,
                                value: total > 0
                                    ? current.clamp(0, total).toDouble()
                                    : 0,
                                onChanged: isActive && total > 0
                                    ? (value) {
                                        player.seek(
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
      },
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
              if (!message.isDeleted && message.isPinned)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.push_pin,
                        size: 13,
                        color: isMine ? Colors.white : AppTheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'BƏRKİDİLİB',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isMine ? Colors.white : AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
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
              if (message.isDeleted)
                const Text(
                  'Bu mesaj silinib.',
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              if (!message.isDeleted && isMedia) buildMedia(isMine),
              if (!message.isDeleted && message.text.isNotEmpty && !isMedia)
                Text(
                  message.text,
                  style: TextStyle(
                    color: isMine ? Colors.white : AppTheme.textPrimary,
                    fontSize: 15,
                  ),
                ),
              if (!message.isDeleted && message.reactions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Wrap(
                    spacing: 5,
                    children: () {
                      final counts = <String, int>{};
                      for (final emoji in message.reactions.values) {
                        counts[emoji] = (counts[emoji] ?? 0) + 1;
                      }
                      return counts.entries.map((entry) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isMine ? Colors.white24 : Colors.black12,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '${entry.key} ${entry.value}',
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  isMine ? Colors.white : AppTheme.textPrimary,
                            ),
                          ),
                        );
                      }).toList();
                    }(),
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
