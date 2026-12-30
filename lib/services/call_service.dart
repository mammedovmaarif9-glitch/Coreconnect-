import 'chat_service.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

class CallService {
  CallService._();

  static final CallService instance = CallService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  final ValueNotifier<MediaStream?> localStreamNotifier =
      ValueNotifier<MediaStream?>(null);
  final ValueNotifier<MediaStream?> remoteStreamNotifier =
      ValueNotifier<MediaStream?>(null);
  final ValueNotifier<RTCPeerConnectionState> connectionStateNotifier =
      ValueNotifier<RTCPeerConnectionState>(
    RTCPeerConnectionState.RTCPeerConnectionStateNew,
  );

  StreamSubscription? _callSubscription;
  StreamSubscription? _candidateSubscription;

  String? _activeCallId;
  String? _remoteUid;
  bool _remoteDescriptionSet = false;
  final List<RTCIceCandidate> _pendingRemoteCandidates = [];

  String? get remoteUid => _remoteUid;
  final ValueNotifier<bool> remoteEndedNotifier = ValueNotifier<bool>(false);

  bool _isCaller = false;
  bool _isCallActive = false;
  bool _isVideoCall = false;
  bool _isMuted = false;

  bool get isCallActive => _isCallActive;
  bool get isVideoCall => _isVideoCall;
  bool get isMuted => _isMuted;
  String? get activeCallId => _activeCallId;

  String get _currentUid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Əvvəlcə hesaba daxil olmalısan.');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _calls =>
      _firestore.collection('calls');

  Future<void> _requestMicrophonePermission() async {
    final status = await Permission.microphone.request();

    if (!status.isGranted) {
      throw Exception('Mikrofon icazəsi verilməyib.');
    }
  }

  Future<void> _createConnection({
    required bool video,
  }) async {
    connectionStateNotifier.value =
        RTCPeerConnectionState.RTCPeerConnectionStateNew;

    await _requestMicrophonePermission();

    if (video) {
      final cameraStatus = await Permission.camera.request();
      if (!cameraStatus.isGranted) {
        throw Exception('Kamera icazəsi verilməyib.');
      }
    }

    final configuration = {
      'iceServers': [
        {'urls': 'stun:stun.relay.metered.ca:80'},
        {
          'urls': 'turn:global.relay.metered.ca:80',
          'username': 'd0c6e5d72c07f41fc4b4d067',
          'credential': 'kUoL+sI7wPJHP4ee',
        },
        {
          'urls': 'turn:global.relay.metered.ca:80?transport=tcp',
          'username': 'd0c6e5d72c07f41fc4b4d067',
          'credential': 'kUoL+sI7wPJHP4ee',
        },
        {
          'urls': 'turn:global.relay.metered.ca:443',
          'username': 'd0c6e5d72c07f41fc4b4d067',
          'credential': 'kUoL+sI7wPJHP4ee',
        },
        {
          'urls': 'turns:global.relay.metered.ca:443?transport=tcp',
          'username': 'd0c6e5d72c07f41fc4b4d067',
          'credential': 'kUoL+sI7wPJHP4ee',
        },
      ],
    };

    _peerConnection = await createPeerConnection(configuration);

    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video,
    });
    localStreamNotifier.value = _localStream;

    _peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams.first;
        remoteStreamNotifier.value = _remoteStream;
      }
    };

    for (final track in _localStream!.getTracks()) {
      await _peerConnection!.addTrack(track, _localStream!);
    }

    _peerConnection!.onConnectionState = (state) {
      connectionStateNotifier.value = state;

      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        _isCallActive = false;
      }
    };
  }

  Future<bool> startVoiceCall(String userId) async {
    final targetUid = userId.trim();

    if (targetUid.isEmpty ||
        targetUid == _currentUid ||
        _isCallActive ||
        _activeCallId != null) {
      return false;
    }

    try {
      if (await ChatService.instance.isBlockedByEitherUser(targetUid)) {
        return false;
      }

      await _createConnection(video: false);

      _isCaller = true;

      remoteEndedNotifier.value = false;
      _remoteUid = targetUid;
      _isVideoCall = false;

      final callRef = _calls.doc();
      _activeCallId = callRef.id;

      _peerConnection!.onIceCandidate = (candidate) async {
        if (candidate.candidate == null) return;

        try {
          await callRef.collection('callerCandidates').add({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          });
        } catch (e) {
          debugPrint('Caller ICE candidate error: $e');
        }
      };

      final offer = await _peerConnection!.createOffer();
      await callRef.set({
        'callerId': _currentUid,
        'calleeId': targetUid,
        'type': 'voice',
        'status': 'ringing',
        'offer': {
          'type': offer.type,
          'sdp': offer.sdp,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _peerConnection!.setLocalDescription(offer);

      _isCallActive = true;
      _listenForAnswer(callRef);
      _listenForRemoteCandidates(
        callRef.collection('calleeCandidates'),
      );

      return true;
    } catch (_) {
      final failedCallId = _activeCallId;
      if (failedCallId != null) {
        try {
          await _calls.doc(failedCallId).update({
            'status': 'ended',
            'endedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Yarımçıq zəng sənədi bağlanmadı: $e');
        }
      }
      await _releaseResources();
      rethrow;
    }
  }

  Future<bool> startVideoCall(String userId) async {
    final targetUid = userId.trim();

    if (targetUid.isEmpty ||
        targetUid == _currentUid ||
        _isCallActive ||
        _activeCallId != null) {
      return false;
    }

    try {
      if (await ChatService.instance.isBlockedByEitherUser(targetUid)) {
        return false;
      }

      await _createConnection(video: true);

      _isCaller = true;

      remoteEndedNotifier.value = false;
      _remoteUid = targetUid;
      _isVideoCall = true;

      final callRef = _calls.doc();
      _activeCallId = callRef.id;

      _peerConnection!.onIceCandidate = (candidate) async {
        if (candidate.candidate == null) return;

        try {
          await callRef.collection('callerCandidates').add({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          });
        } catch (e) {
          debugPrint('Caller ICE candidate error: $e');
        }
      };

      final offer = await _peerConnection!.createOffer();
      await callRef.set({
        'callerId': _currentUid,
        'calleeId': targetUid,
        'type': 'video',
        'status': 'ringing',
        'offer': {
          'type': offer.type,
          'sdp': offer.sdp,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _peerConnection!.setLocalDescription(offer);

      _isCallActive = true;
      _listenForAnswer(callRef);
      _listenForRemoteCandidates(
        callRef.collection('calleeCandidates'),
      );

      return true;
    } catch (_) {
      final failedCallId = _activeCallId;
      if (failedCallId != null) {
        try {
          await _calls.doc(failedCallId).update({
            'status': 'ended',
            'endedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Yarımçıq zəng sənədi bağlanmadı: $e');
        }
      }
      await _releaseResources();
      rethrow;
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchIncomingCalls() {
    return _calls
        .where('calleeId', isEqualTo: _currentUid)
        .where('status', isEqualTo: 'ringing')
        .snapshots();
  }

  Future<void> acceptCall(String callId) async {
    if (_activeCallId != null) {
      throw Exception('Artıq aktiv zəng mövcuddur.');
    }

    final callRef = _calls.doc(callId);
    final snapshot = await callRef.get();

    if (!snapshot.exists) {
      throw Exception('Zəng tapılmadı.');
    }

    final data = snapshot.data()!;

    if (data['calleeId'] != _currentUid || data['status'] != 'ringing') {
      throw Exception('Bu zəngi qəbul etmək mümkün deyil.');
    }

    final video = data['type'] == 'video';

    try {
      await _createConnection(video: video);

      _activeCallId = callId;
      _isCaller = false;
      remoteEndedNotifier.value = false;
      _remoteUid = data['callerId']?.toString();
      _isVideoCall = video;

      _peerConnection!.onIceCandidate = (candidate) async {
        if (candidate.candidate == null) return;

        try {
          await callRef.collection('calleeCandidates').add({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          });
        } catch (e) {
          debugPrint('Callee ICE candidate error: $e');
        }
      };

      final offerData = Map<String, dynamic>.from(data['offer']);

      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(
          offerData['sdp'] as String,
          offerData['type'] as String,
        ),
      );

      _remoteDescriptionSet = true;
      await _flushRemoteCandidates();

      final answer = await _peerConnection!.createAnswer();
      await _peerConnection!.setLocalDescription(answer);

      await callRef.update({
        'answer': {
          'type': answer.type,
          'sdp': answer.sdp,
        },
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      _isCallActive = true;

      _listenForRemoteCandidates(
        callRef.collection('callerCandidates'),
      );
      _listenForRemoteEnd(callRef);
    } catch (_) {
      try {
        await callRef.update({
          'status': 'ended',
          'endedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('Qəbul zamanı zəng sənədi bağlanmadı: $e');
      }

      await _releaseResources();
      rethrow;
    }
  }

  Future<void> rejectCall(String callId) async {
    final callRef = _calls.doc(callId);
    final snapshot = await callRef.get();

    if (!snapshot.exists) return;

    final data = snapshot.data();
    if (data == null || data['calleeId'] != _currentUid) {
      throw Exception('Bu zəngi rədd etmək icazən yoxdur.');
    }

    if (data['status'] != 'ringing') {
      throw Exception('Bu zəng artıq aktiv deyil.');
    }

    await callRef.update({
      'status': 'rejected',
      'endedAt': FieldValue.serverTimestamp(),
    });
  }

  void _listenForRemoteEnd(
    DocumentReference<Map<String, dynamic>> callRef,
  ) {
    _callSubscription?.cancel();

    _callSubscription = callRef.snapshots().listen(
      (snapshot) async {
        final status = snapshot.data()?['status'];

        if (!snapshot.exists || status == 'ended' || status == 'rejected') {
          remoteEndedNotifier.value = true;
          await _releaseResources();
        }
      },
      onError: (Object error) {
        debugPrint('Zəng statusu izləmə xətası: $error');
      },
    );
  }

  void _listenForAnswer(
    DocumentReference<Map<String, dynamic>> callRef,
  ) {
    _callSubscription?.cancel();

    _callSubscription = callRef.snapshots().listen(
      (snapshot) async {
        try {
          if (!snapshot.exists || !_isCaller) return;

          final data = snapshot.data();
          if (data == null) return;

          if (data['status'] == 'rejected' || data['status'] == 'ended') {
            await _releaseResources();
            return;
          }

          final answerData = data['answer'];

          if (answerData != null && _peerConnection != null) {
            final description = await _peerConnection!.getRemoteDescription();

            if (description == null) {
              await _peerConnection!.setRemoteDescription(
                RTCSessionDescription(
                  answerData['sdp'] as String,
                  answerData['type'] as String,
                ),
              );

              _remoteDescriptionSet = true;
              await _flushRemoteCandidates();
            }
          }
        } catch (e) {
          debugPrint('Zəng cavabını qəbul edərkən xəta: $e');
          await _releaseResources();
        }
      },
      onError: (Object error) {
        debugPrint('Zəng cavab axınında xəta: $error');
      },
    );
  }

  Future<void> _addRemoteCandidate(RTCIceCandidate candidate) async {
    if (_peerConnection == null) return;

    if (!_remoteDescriptionSet) {
      _pendingRemoteCandidates.add(candidate);
      return;
    }

    await _peerConnection!.addCandidate(candidate);
  }

  Future<void> _flushRemoteCandidates() async {
    final pending = List<RTCIceCandidate>.from(_pendingRemoteCandidates);
    _pendingRemoteCandidates.clear();

    for (final candidate in pending) {
      if (_peerConnection == null) return;

      try {
        await _peerConnection!.addCandidate(candidate);
      } catch (e) {
        debugPrint('ICE candidate əlavə edilə bilmədi: $e');
      }
    }
  }

  void _listenForRemoteCandidates(
    CollectionReference<Map<String, dynamic>> collection,
  ) {
    _candidateSubscription?.cancel();

    _candidateSubscription = collection.snapshots().listen(
      (snapshot) async {
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) continue;

          try {
            final data = change.doc.data();
            if (data == null || _peerConnection == null) continue;

            await _addRemoteCandidate(
              RTCIceCandidate(
                data['candidate'] as String?,
                data['sdpMid'] as String?,
                (data['sdpMLineIndex'] as num?)?.toInt(),
              ),
            );
          } catch (e) {
            debugPrint('Remote ICE candidate error: $e');
          }
        }
      },
      onError: (Object error) {
        debugPrint('ICE candidate stream error: $error');
      },
    );
  }

  void toggleMute() {
    _isMuted = !_isMuted;

    for (final track in _localStream?.getAudioTracks() ?? []) {
      track.enabled = !_isMuted;
    }
  }

  Future<void> endCall() async {
    final callId = _activeCallId;

    if (callId != null) {
      try {
        await _calls.doc(callId).update({
          'status': 'ended',
          'endedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('Zəng statusu yenilənmədi: $e');
      }
    }

    await _releaseResources();
  }

  Future<void> _releaseResources() async {
    try {
      await _callSubscription?.cancel();
    } catch (e) {
      debugPrint('Call subscription bağlanmadı: $e');
    }

    try {
      await _candidateSubscription?.cancel();
    } catch (e) {
      debugPrint('Candidate subscription bağlanmadı: $e');
    }

    _callSubscription = null;
    _candidateSubscription = null;

    final local = _localStream;
    final remote = _remoteStream;
    final peer = _peerConnection;

    _localStream = null;
    _remoteStream = null;
    _peerConnection = null;

    localStreamNotifier.value = null;
    remoteStreamNotifier.value = null;

    if (local != null) {
      for (final track in local.getTracks()) {
        try {
          await track.stop();
        } catch (e) {
          debugPrint('Local track dayandırılmadı: $e');
        }
      }
      try {
        await local.dispose();
      } catch (e) {
        debugPrint('Local stream bağlanmadı: $e');
      }
    }

    try {
      await remote?.dispose();
    } catch (e) {
      debugPrint('Remote stream bağlanmadı: $e');
    }

    try {
      await peer?.close();
    } catch (e) {
      debugPrint('Peer connection bağlanmadı: $e');
    }

    _activeCallId = null;
    _remoteUid = null;
    _remoteDescriptionSet = false;
    _pendingRemoteCandidates.clear();
    _isCaller = false;
    _isCallActive = false;
    _isVideoCall = false;
    _isMuted = false;

    connectionStateNotifier.value =
        RTCPeerConnectionState.RTCPeerConnectionStateClosed;
  }
}
