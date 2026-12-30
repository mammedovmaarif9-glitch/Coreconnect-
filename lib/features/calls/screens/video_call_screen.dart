import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../../core/theme/app_background.dart';
import '../../../services/call_service.dart';

class VideoCallScreen extends StatefulWidget {
  final String contactName;
  final String contactUid;
  final String? incomingCallId;

  const VideoCallScreen({
    super.key,
    required this.contactName,
    required this.contactUid,
    this.incomingCallId,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  bool _isEnding = false;

  final CallService _callService = CallService.instance;
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();

  bool _loading = true;
  bool _muted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _callService.connectionStateNotifier.addListener(_onConnectionStateChanged);
    _callService.remoteEndedNotifier.addListener(_onRemoteEnded);
    _initializeCall();
  }

  void _onConnectionStateChanged() {
    if (!mounted) return;

    final state = _callService.connectionStateNotifier.value;

    if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
      setState(() => _error = 'Video zəng bağlantısı uğursuz oldu.');
    } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
      setState(() => _error = 'Video zəng bağlantısı kəsildi.');
    } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
      setState(() => _error = null);
    }
  }

  Future<void> _initializeCall() async {
    try {
      await _localRenderer.initialize();
      await _remoteRenderer.initialize();

      final started = widget.incomingCallId != null
          ? true
          : await _callService.startVideoCall(widget.contactUid);
      if (!started) {
        throw Exception('Video zəngi başlatmaq mümkün olmadı.');
      }

      _localRenderer.srcObject = _callService.localStreamNotifier.value;

      _callService.localStreamNotifier.addListener(_updateLocalStream);
      _callService.remoteStreamNotifier.addListener(_updateRemoteStream);

      _updateLocalStream();
      _updateRemoteStream();

      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _updateLocalStream() {
    _localRenderer.srcObject = _callService.localStreamNotifier.value;
  }

  void _updateRemoteStream() {
    _remoteRenderer.srcObject = _callService.remoteStreamNotifier.value;
  }

  void _onRemoteEnded() {
    if (!mounted || _isEnding) return;

    if (_callService.remoteEndedNotifier.value) {
      _isEnding = true;
      Navigator.of(context).pop();
    }
  }

  Future<void> _endCall() async {
    if (_isEnding) return;

    _isEnding = true;
    await _callService.endCall();

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _callService.connectionStateNotifier.removeListener(_onConnectionStateChanged);
    _callService.remoteEndedNotifier.removeListener(_onRemoteEnded);
    _callService.localStreamNotifier.removeListener(_updateLocalStream);
    _callService.remoteStreamNotifier.removeListener(_updateRemoteStream);
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: _remoteRenderer.srcObject != null
                    ? RTCVideoView(
                        _remoteRenderer,
                        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      )
                    : Container(
                        color: const Color(0xFF101426),
                        child: Center(
                          child: _loading
                              ? const CircularProgressIndicator()
                              : Text(
                                  _error ?? 'Qarşı tərəfin görüntüsü gözlənilir...',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                        ),
                      ),
              ),
              Positioned(
                top: 18,
                left: 18,
                right: 18,
                child: Text(
                  widget.contactName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Positioned(
                top: 65,
                right: 18,
                width: 112,
                height: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    color: const Color(0xFF202740),
                    child: RTCVideoView(
                      _localRenderer,
                      mirror: true,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 35,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _controlButton(
                      icon: _muted ? Icons.mic_off : Icons.mic,
                      color: const Color(0xFF30364D),
                      onPressed: () {
                        _callService.toggleMute();
                        setState(() => _muted = _callService.isMuted);
                      },
                    ),
                    const SizedBox(width: 28),
                    _controlButton(
                      icon: Icons.call_end,
                      color: const Color(0xFFFF4567),
                      onPressed: _endCall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controlButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 62,
      height: 62,
      child: FloatingActionButton(
        heroTag: null,
        backgroundColor: color,
        onPressed: onPressed,
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }
}
