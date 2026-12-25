class CallService {
  bool _isCallActive = false;
  bool _isVideoCall = false;
  bool _isMuted = false;

  bool get isCallActive => _isCallActive;
  bool get isVideoCall => _isVideoCall;
  bool get isMuted => _isMuted;

  Future<bool> startVoiceCall(String userId) async {
    if (userId.trim().isEmpty || _isCallActive) {
      return false;
    }

    // WebRTC connection will be implemented later.
    return false;
  }

  Future<bool> startVideoCall(String userId) async {
    if (userId.trim().isEmpty || _isCallActive) {
      return false;
    }

    // Camera, microphone and WebRTC will be connected later.
    return false;
  }

  void toggleMute() {
    _isMuted = !_isMuted;
  }

  Future<void> endCall() async {
    _isCallActive = false;
    _isVideoCall = false;
    _isMuted = false;
  }
}