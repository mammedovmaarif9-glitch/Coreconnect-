import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../services/call_service.dart';
import 'incoming_call_dialog.dart';

class IncomingCallListener extends StatefulWidget {
  final Widget child;

  const IncomingCallListener({
    super.key,
    required this.child,
  });

  @override
  State<IncomingCallListener> createState() =>
      _IncomingCallListenerState();
}

class _IncomingCallListenerState extends State<IncomingCallListener> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  final Set<String> _seenCallIds = {};
  final List<Map<String, dynamic>> _pendingCalls = [];

  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();

    _subscription = CallService.instance.watchIncomingCalls().listen(
      (snapshot) {
        for (final change in snapshot.docChanges) {
          final doc = change.doc;
          final data = doc.data();
          if (data == null) continue;

          if (data['status'] != 'ringing') continue;

          if (_seenCallIds.add(doc.id)) {
            _pendingCalls.add({
              'id': doc.id,
              'data': data,
            });
          }
        }

        _processPendingCalls();
      },
      onError: (error) {
        debugPrint('Incoming calls listener error: $error');
      },
    );
  }

  Future<void> _processPendingCalls() async {
    if (!mounted || _dialogOpen) return;

    _dialogOpen = true;

    try {
      while (mounted && _pendingCalls.isNotEmpty) {
        final call = _pendingCalls.removeAt(0);
        final data = Map<String, dynamic>.from(call['data']);

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => IncomingCallDialog(
            callId: call['id'] as String,
            callerUid: data['callerId']?.toString() ?? '',
            callType: data['type']?.toString() ?? 'voice',
          ),
        );
      }
    } catch (error) {
      debugPrint('Incoming call dialog error: $error');
    } finally {
      _dialogOpen = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _pendingCalls.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
