import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../features/chat/models/chat_message.dart';
import 'profile_service.dart';

class ChatService {
  ChatService._();

  static final ChatService instance = ChatService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Əvvəlcə hesaba daxil olmalısan.');
    }
    return user.uid;
  }

  String _chatId(String uid1, String uid2) {
    final ids = [uid1, uid2]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Future<void> _ensureChat(String contactUid) async {
    final uid = currentUid;

    await ProfileService.instance.ensureProfile();

    final chatRef =
        _firestore.collection('chats').doc(_chatId(uid, contactUid));

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(chatRef);

      if (!snapshot.exists) {
        transaction.set(chatRef, {
          'members': [uid, contactUid]..sort(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'lastMessage': '',
          'lastSenderId': uid,
        });
      }
    });
  }

  Future<void> sendMessage({
    required String senderId,
    required String text,
    required String contactUid,
    MessageType type = MessageType.text,
    String? filePath,
    String? fileUrl,
  }) async {
    final uid = currentUid;

    if (senderId != uid) {
      throw Exception('Göndərən hesab uyğun deyil.');
    }

    if (uid == contactUid) {
      throw Exception('Özünə mesaj göndərə bilməzsən.');
    }

    final cleanedText = text.trim();
    if (cleanedText.isEmpty && fileUrl == null) return;

    await _ensureChat(contactUid);

    final chatRef =
        _firestore.collection('chats').doc(_chatId(uid, contactUid));

    final messageRef = chatRef.collection('messages').doc();

    final batch = _firestore.batch();

    batch.update(chatRef, {
      'updatedAt': FieldValue.serverTimestamp(),
      'lastMessage': cleanedText.isNotEmpty
          ? cleanedText
          : (type == MessageType.audio ? '🎤 Səsli mesaj' : 'Media'),
      'lastSenderId': uid,
    });

    batch.set(messageRef, {
      'senderId': uid,
      'text': cleanedText,
      'type': type.name,
      if (fileUrl != null) 'fileUrl': fileUrl,
      'createdAt': Timestamp.now(),
    });

    await batch.commit();
  }

  Stream<List<ChatMessage>> watchMessages(String contactUid) {
    if (currentUid == contactUid) {
      throw Exception('Özünlə söhbət aça bilməzsən.');
    }

    return _firestore
        .collection('chats')
        .doc(_chatId(currentUid, contactUid))
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ChatMessage.fromFirestore(
          doc.id,
          doc.data(),
          currentUid,
        );
      }).toList();
    });
  }

  Future<void> deleteMessage({
    required String contactUid,
    required String messageId,
  }) async {
    await _firestore
        .collection('chats')
        .doc(_chatId(currentUid, contactUid))
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  Stream<List<Map<String, dynamic>>> watchChatList() {
    return _firestore
        .collection('chats')
        .where('members', arrayContains: currentUid)
        .snapshots()
        .asyncMap((snapshot) async {
      final chats = await Future.wait(
        snapshot.docs.map((doc) async {
          final data = doc.data();
          final members = List<String>.from(data['members'] ?? []);

          final otherUid = members.firstWhere(
            (id) => id != currentUid,
            orElse: () => '',
          );

          if (otherUid.isEmpty) return null;

          final profile = await _firestore
              .collection('publicProfiles')
              .doc(otherUid)
              .get();

          if (!profile.exists) return null;

          return {
            ...profile.data()!,
            'uid': otherUid,
            'lastMessage': data['lastMessage'] ?? '',
            'updatedAt': data['updatedAt'],
          };
        }),
      );

      final result = chats.whereType<Map<String, dynamic>>().toList();

      result.sort((a, b) {
        final dateA = a['updatedAt'];
        final dateB = b['updatedAt'];

        final timeA = dateA is Timestamp
            ? dateA.millisecondsSinceEpoch
            : 0;
        final timeB = dateB is Timestamp
            ? dateB.millisecondsSinceEpoch
            : 0;

        return timeB.compareTo(timeA);
      });

      return result;
    });
  }
}
