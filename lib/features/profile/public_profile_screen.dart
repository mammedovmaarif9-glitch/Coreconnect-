import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calls/screens/voice_call_screen.dart';
import '../calls/screens/video_call_screen.dart';

class PublicProfileScreen extends StatelessWidget {
  final String contactUid;
  final String contactName;

  const PublicProfileScreen({
    super.key,
    required this.contactUid,
    required this.contactName,
  });

  Future<void> _toggleBlock(
    BuildContext context,
    bool isBlocked,
  ) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null || currentUid == contactUid) return;

    final action = isBlocked ? 'blokdan çıxarmaq' : 'bloklamaq';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('İstifadəçini $action?'),
        content: Text('$contactName istifadəçisini $action istəyirsən?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Xeyr'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bəli'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUid)
        .collection('blockedUsers')
        .doc(contactUid);

    try {
      if (isBlocked) {
        await ref.delete();
      } else {
        await ref.set({
          'uid': contactUid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Əməliyyat alınmadı: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final profileRef = FirebaseFirestore.instance
        .collection('publicProfiles')
        .doc(contactUid);

    final blockedRef = currentUid == null
        ? null
        : FirebaseFirestore.instance
            .collection('users')
            .doc(currentUid)
            .collection('blockedUsers')
            .doc(contactUid);

    return Scaffold(
      backgroundColor: const Color(0xFF101426),
      appBar: AppBar(
        title: const Text('İstifadəçi profili'),
        backgroundColor: Colors.transparent,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: profileRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.data();
          if (data == null) {
            return const Center(
              child: Text(
                'Profil tapılmadı.',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          final name = (data['username'] ?? contactName).toString();
          final photoUrl = data['photoUrl']?.toString();
          final publicId = (data['publicId'] ?? '').toString();

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: blockedRef?.snapshots(),
            builder: (context, blockSnapshot) {
              final isBlocked = blockSnapshot.data?.exists ?? false;

              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: CircleAvatar(
                      radius: 58,
                      backgroundColor: const Color(0xFF7452C8),
                      backgroundImage: photoUrl != null &&
                              photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl == null || photoUrl.isEmpty
                          ? const Icon(
                              Icons.person,
                              size: 58,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    color: const Color(0xFF202640),
                    child: ListTile(
                      leading: const Icon(
                        Icons.badge_outlined,
                        color: Colors.deepPurpleAccent,
                      ),
                      title: const Text(
                        'İctimai ID',
                        style: TextStyle(color: Colors.white70),
                      ),
                      subtitle: Text(
                        publicId.isEmpty ? 'ID mövcud deyil' : publicId,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'ID-ni kopyala',
                        icon: const Icon(
                          Icons.copy,
                          color: Colors.white,
                        ),
                        onPressed: publicId.isEmpty
                            ? null
                            : () async {
                                await Clipboard.setData(
                                  ClipboardData(text: publicId),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('CC-ID kopyalandı.'),
                                  ),
                                );
                              },
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.call),
                          label: const Text('Səsli zəng'),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => VoiceCallScreen(
                                  contactName: name,
                                  contactUid: contactUid,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.videocam),
                          label: const Text('Video zəng'),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => VideoCallScreen(
                                  contactName: name,
                                  contactUid: contactUid,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    icon: Icon(
                      isBlocked ? Icons.lock_open : Icons.block,
                    ),
                    label: Text(
                      isBlocked ? 'Blokdan çıxar' : 'İstifadəçini blokla',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isBlocked
                          ? Colors.greenAccent
                          : Colors.redAccent,
                    ),
                    onPressed: () => _toggleBlock(
                      context,
                      isBlocked,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
