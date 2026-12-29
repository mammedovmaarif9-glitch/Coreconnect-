import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../services/call_service.dart';
import '../screens/voice_call_screen.dart';
import '../screens/video_call_screen.dart';

class IncomingCallDialog extends StatefulWidget {
  final String callId;
  final String callerUid;
  final String callType;

  const IncomingCallDialog({
    super.key,
    required this.callId,
    required this.callerUid,
    required this.callType,
  });

  @override
  State<IncomingCallDialog> createState() => _IncomingCallDialogState();
}

class _IncomingCallDialogState extends State<IncomingCallDialog> {
  bool _processing = false;

  Future<void> _acceptCall() async {
    if (_processing) return;

    setState(() => _processing = true);

    try {
      final profile = await FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(widget.callerUid)
          .get();

      final data = profile.data() ?? {};
      final name = data['username']?.toString() ?? 'İstifadəçi';

      await CallService.instance.acceptCall(widget.callId);

      if (!mounted) return;

      Navigator.of(context).pop();

      final screen = widget.callType == 'video'
          ? VideoCallScreen(
              contactName: name,
              contactUid: widget.callerUid,
              incomingCallId: widget.callId,
            )
          : VoiceCallScreen(
              contactName: name,
              contactUid: widget.callerUid,
              incomingCallId: widget.callId,
            );

      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => screen),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _processing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Zəngi qəbul etmək olmadı: $e')),
      );
    }
  }

  Future<void> _rejectCall() async {
    if (_processing) return;

    setState(() => _processing = true);

    try {
      await CallService.instance.rejectCall(widget.callId);

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;

      setState(() => _processing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Zəngi rədd etmək olmadı: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF17152D),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Text(
        widget.callType == 'video' ? 'Gələn video zəng' : 'Gələn səsli zəng',
        style: const TextStyle(color: Colors.white),
        textAlign: TextAlign.center,
      ),
      content: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('publicProfiles')
            .doc(widget.callerUid)
            .get(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};
          final name = data['username']?.toString() ?? 'İstifadəçi';
          final photo = data['photoUrl']?.toString() ?? '';

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 38,
                backgroundImage:
                    photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isEmpty
                    ? const Icon(Icons.person, size: 38)
                    : null,
              ),
              const SizedBox(height: 14),
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sizə zəng edir...',
                style: TextStyle(color: Colors.white60),
              ),
            ],
          );
        },
      ),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        IconButton.filled(
          onPressed: _processing ? null : _rejectCall,
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFFFF4567),
          ),
          icon: const Icon(Icons.call_end, color: Colors.white),
          tooltip: 'Rədd et',
        ),
        IconButton.filled(
          onPressed: _processing ? null : _acceptCall,
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFF20B879),
          ),
          icon: const Icon(Icons.call, color: Colors.white),
          tooltip: 'Qəbul et',
        ),
      ],
    );
  }
}
