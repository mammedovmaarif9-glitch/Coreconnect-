import 'dart:convert';
import 'dart:io';

import 'package:record/record.dart';

class VoiceMessageService {
  VoiceMessageService._();

  static final VoiceMessageService instance = VoiceMessageService._();

  final AudioRecorder _recorder = AudioRecorder();

  Future<bool> get isRecording => _recorder.isRecording();

  Future<bool> startRecording(String filePath) async {
    final hasPermission = await _recorder.hasPermission();

    if (!hasPermission) {
      throw Exception('Mikrofon icazəsi verilməyib.');
    }

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 22050,
      ),
      path: filePath,
    );

    return true;
  }

  Future<String?> stopRecordingAndUpload() async {
    final path = await _recorder.stop();

    if (path == null) return null;

    final file = File(path);

    try {
      if (!await file.exists()) {
        throw Exception('Səs faylı tapılmadı.');
      }

      final bytes = await file.readAsBytes();
      final encoded = base64Encode(bytes);

      if (encoded.length > 700 * 1024) {
        throw Exception('Səs mesajı çox uzundur. Daha qısa yaz.');
      }

      return encoded;
    } finally {
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<void> cancelRecording() async {
    if (await _recorder.isRecording()) {
      await _recorder.cancel();
    }
  }

  Future<void> dispose() async {
    await _recorder.dispose();
  }
}
