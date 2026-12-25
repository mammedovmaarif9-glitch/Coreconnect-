import 'package:flutter/material.dart';

class CallControls extends StatelessWidget {
  final bool isMuted;
  final bool isSpeakerOn;
  final VoidCallback onMute;
  final VoidCallback onSpeaker;
  final VoidCallback onEndCall;

  const CallControls({
    super.key,
    required this.isMuted,
    required this.isSpeakerOn,
    required this.onMute,
    required this.onSpeaker,
    required this.onEndCall,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _controlButton(
          icon: isMuted ? Icons.mic_off : Icons.mic,
          label: isMuted ? 'Səs bağlı' : 'Səsi bağla',
          onPressed: onMute,
        ),
        _controlButton(
          icon: isSpeakerOn ? Icons.volume_up : Icons.volume_down,
          label: 'Dinamik',
          onPressed: onSpeaker,
        ),
        _controlButton(
          icon: Icons.call_end,
          label: 'Bitir',
          backgroundColor: Colors.red,
          onPressed: onEndCall,
        ),
      ],
    );
  }

  Widget _controlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color backgroundColor = const Color(0xFF334155),
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          onPressed: onPressed,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: backgroundColor,
            foregroundColor: Colors.white,
            fixedSize: const Size(58, 58),
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          style: const TextStyle(color: Colors.white),
        ),
      ],
    );
  }
}