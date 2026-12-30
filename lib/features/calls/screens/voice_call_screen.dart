import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../../core/theme/app_background.dart';
import '../../../services/call_service.dart';
import '../widgets/call_controls.dart';

class VoiceCallScreen extends StatefulWidget {
  final String contactName;
  final String contactUid;
  final String? incomingCallId;

  const VoiceCallScreen({
    super.key,
    required this.contactName,
    required this.contactUid,
    this.incomingCallId,
  });

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen> {
  final CallService _callService = CallService.instance;

  bool isMuted = false;
  bool isSpeakerOn = false;
  bool isConnecting = true;
  bool isEnding = false;
  String callStatus = 'Zəng başladılır...';
  String? callError;

  @override
  void initState() {
    super.initState();
    _callService.connectionStateNotifier.addListener(_onConnectionStateChanged);
    _callService.remoteEndedNotifier.addListener(_onRemoteEnded);
    _startCall();
  }

  void _onConnectionStateChanged() {
    if (!mounted) return;

    final state = _callService.connectionStateNotifier.value;

    setState(() {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        isConnecting = false;
        callStatus = 'Zəng aktivdir';
        callError = null;
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnecting) {
        isConnecting = true;
        callStatus = 'Bağlantı qurulur...';
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        isConnecting = false;
        callStatus = 'Bağlantı uğursuz oldu';
        callError = 'İnternet bağlantısını yoxlayın.';
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        isConnecting = false;
        callStatus = 'Bağlantı kəsildi';
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        isConnecting = false;
        callStatus = 'Zəng bitdi';
      }
    });
  }

  Future<void> _startCall() async {
    try {
      final started = widget.incomingCallId != null
          ? true
          : await _callService.startVoiceCall(widget.contactUid);

      if (!mounted) return;

      if (!started) {
        setState(() {
          isConnecting = false;
          callError = 'Zəng başlatmaq mümkün olmadı.';
          callStatus = 'Zəng başladılmadı';
        });
        return;
      }

      setState(() {
        isConnecting = false;
        callStatus = widget.incomingCallId != null
            ? 'Zəngə qoşuldunuz'
            : 'Qarşı tərəfin cavabı gözlənilir...';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isConnecting = false;
        callError = e.toString().replaceFirst('Exception: ', '');
        callStatus = 'Zəng xətası';
      });
    }
  }

  void _toggleMute() {
    _callService.toggleMute();

    setState(() {
      isMuted = _callService.isMuted;
    });
  }

  Future<void> _toggleSpeaker() async {
    final nextValue = !isSpeakerOn;

    try {
      await Helper.setSpeakerphoneOn(nextValue);

      if (!mounted) return;

      setState(() {
        isSpeakerOn = nextValue;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        callError = 'Dinamik dəyişdirilə bilmədi.';
      });
    }
  }

  void _onRemoteEnded() {
    if (!mounted || isEnding) return;

    if (_callService.remoteEndedNotifier.value) {
      isEnding = true;
      Navigator.of(context).pop();
    }
  }

  Future<void> _endCall() async {
    if (isEnding) return;

    setState(() {
      isEnding = true;
      callStatus = 'Zəng bağlanır...';
    });

    try {
      await _callService.endCall();
    } finally {
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  void dispose() {
    _callService.connectionStateNotifier.removeListener(_onConnectionStateChanged);
    _callService.remoteEndedNotifier.removeListener(_onRemoteEnded);
    if (_callService.isCallActive && !isEnding) {
      _callService.endCall();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.contactName.trim().isNotEmpty
        ? widget.contactName.trim()[0].toUpperCase()
        : '?';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _endCall,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.white70,
                        size: 30,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'SƏSLİ ZƏNG',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                width: 154,
                height: 154,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFB69CFF),
                      Color(0xFF6750C8),
                      Color(0xFF2464A5),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.35),
                      blurRadius: 45,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(5),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF17152D),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 62,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Text(
                widget.contactName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              if (isConnecting)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFB69CFF),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                callStatus,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              if (callError != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    callError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 35),
                padding: const EdgeInsets.symmetric(
                  vertical: 25,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF151A2E).withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: CallControls(
                  isMuted: isMuted,
                  isSpeakerOn: isSpeakerOn,
                  onMute: _toggleMute,
                  onSpeaker: _toggleSpeaker,
                  onEndCall: _endCall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
