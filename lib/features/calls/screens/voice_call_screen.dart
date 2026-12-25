import 'package:flutter/material.dart';
import '../widgets/call_controls.dart';

class VoiceCallScreen extends StatefulWidget {
  final String contactName;

  const VoiceCallScreen({
    super.key,
    required this.contactName,
  });

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen> {
  bool isMuted = false;
  bool isSpeakerOn = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF172033),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 30),
              child: Text(
                'Səsli zəng',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
            ),
            Column(
              children: [
                CircleAvatar(
                  radius: 58,
                  backgroundColor: Colors.white12,
                  child: Text(
                    widget.contactName.isNotEmpty
                        ? widget.contactName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  widget.contactName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Zəng ekranı — zəng xidməti hələ qoşulmayıb',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 45),
              child: CallControls(
                isMuted: isMuted,
                isSpeakerOn: isSpeakerOn,
                onMute: () {
                  setState(() => isMuted = !isMuted);
                },
                onSpeaker: () {
                  setState(() => isSpeakerOn = !isSpeakerOn);
                },
                onEndCall: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}