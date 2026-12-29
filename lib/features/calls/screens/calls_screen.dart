import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_background.dart';

class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Əvvəlcə hesaba daxil ol.')),
      );
    }

    final firestore = FirebaseFirestore.instance;

    final outgoing = firestore
        .collection('calls')
        .where('callerId', isEqualTo: uid)
        .snapshots();

    final incoming = firestore
        .collection('calls')
        .where('calleeId', isEqualTo: uid)
        .snapshots();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Zənglər',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: AppBackground(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: outgoing,
          builder: (context, outgoingSnapshot) {
            if (outgoingSnapshot.hasError) {
              return _message('Zəng tarixçəsi yüklənmədi.');
            }

            if (!outgoingSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: incoming,
              builder: (context, incomingSnapshot) {
                if (incomingSnapshot.hasError) {
                  return _message('Zəng tarixçəsi yüklənmədi.');
                }

                if (!incomingSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final calls = <String,
                    QueryDocumentSnapshot<Map<String, dynamic>>>{};

                for (final doc in outgoingSnapshot.data!.docs) {
                  calls[doc.id] = doc;
                }

                for (final doc in incomingSnapshot.data!.docs) {
                  calls[doc.id] = doc;
                }

                final sortedCalls = calls.values.toList()
                  ..sort((a, b) {
                    final aTime = a.data()['createdAt'];
                    final bTime = b.data()['createdAt'];

                    final aDate = aTime is Timestamp
                        ? aTime.millisecondsSinceEpoch
                        : 0;
                    final bDate = bTime is Timestamp
                        ? bTime.millisecondsSinceEpoch
                        : 0;

                    return bDate.compareTo(aDate);
                  });

                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
                  children: [
                    const Text(
                      'Son zənglər',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (sortedCalls.isEmpty)
                      _message('Hələ zəng tarixçəsi yoxdur.')
                    else
                      for (final call in sortedCalls)
                        _buildCallTile(call, uid),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _message(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
      ),
    );
  }

  Widget _buildCallTile(
    QueryDocumentSnapshot<Map<String, dynamic>> call,
    String uid,
  ) {
    final data = call.data();
    final callerId = data['callerId']?.toString() ?? '';
    final remoteUid =
        callerId == uid ? data['calleeId']?.toString() ?? '' : callerId;

    final isVideo = data['type'] == 'video';
    final isOutgoing = callerId == uid;
    final status = data['status']?.toString() ?? '';

    final timestamp = data['createdAt'];
    final date = timestamp is Timestamp
        ? timestamp.toDate()
        : null;

    final dateText = date == null
        ? 'Tarix məlum deyil'
        : '${date.day.toString().padLeft(2, '0')}.'
          '${date.month.toString().padLeft(2, '0')}.'
          '${date.year}  '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';

    final statusText = switch (status) {
      'ringing' => 'Zəng gözləyir',
      'accepted' => 'Qəbul edilib',
      'rejected' => 'Rədd edilib',
      'ended' => 'Bitib',
      _ => 'Naməlum status',
    };

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(remoteUid)
          .get(),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data?.data();
        final name = profile?['username']?.toString().isNotEmpty == true
            ? profile!['username'].toString()
            : profile?['displayName']?.toString().isNotEmpty == true
                ? profile!['displayName'].toString()
                : 'CoreConnect istifadəçisi';

        final photoUrl = profile?['photoUrl']?.toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 8,
            ),
            leading: CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFF151A2E),
              backgroundImage:
                  photoUrl != null && photoUrl.isNotEmpty
                      ? NetworkImage(photoUrl)
                      : null,
              child: photoUrl == null || photoUrl.isEmpty
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            title: Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                '$dateText\n${isOutgoing ? 'Gedən' : 'Gələn'} • $statusText',
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
            isThreeLine: true,
            trailing: Icon(
              isVideo ? Icons.videocam_rounded : Icons.call_rounded,
              color: const Color(0xFF22D3EE),
              size: 23,
            ),
          ),
        );
      },
    );
  }
}
