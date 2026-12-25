import 'package:flutter/material.dart';

class VideoCallScreen extends StatelessWidget {
  final String contactName;

  const VideoCallScreen({
    super.key,
    required this.contactName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Video zəng'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.videocam_off,
              color: Colors.white,
              size: 80,
            ),
            const SizedBox(height: 20),
            Text(
              contactName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Video zəng xidməti hələ qoşulmayıb.',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 35),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              iconSize: 32,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.call_end),
            ),
          ],
        ),
      ),
    );
  }
}
