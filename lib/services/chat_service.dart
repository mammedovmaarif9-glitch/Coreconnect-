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

  Future<bool> isBlockedByEitherUser(String contactUid) async {
    final uid = currentUid;

    final myBlock = await _firestore
        .collection('users')
        .doc(uid)
        .collection('blockedUsers')
        .doc(contactUid)
        .get();

    final theirBlock = await _firestore
        .collection('users')
        .doc(contactUid)
        .collection('blockedUsers')
        .doc(uid)
        .get();

    return myBlock.exists || theirBlock.exists;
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

    if (await isBlockedByEitherUser(contactUid)) {
      throw Exception('Bu istifadəçi ilə mesajlaşmaq mümkün deyil.');
    }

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
      'createdAt': FieldValue.serverTimestamp(),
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
      return snapshot.docs
          .where((doc) {
            final hidden = List<String>.from(
              doc.data()['deletedFor'] ?? const [],
            );
            return !hidden.contains(currentUid);
          })
          .map((doc) => ChatMessage.fromFirestore(
                doc.id,
                doc.data(),
                currentUid,
              ))
          .toList();
    });
  }

  Future<void> setMessageReaction({
    required String contactUid,
    required String messageId,
    required String emoji,
  }) async {
    final uid = currentUid;
    final ref = _firestore
        .collection('chats')
        .doc(_chatId(uid, contactUid))
        .collection('messages')
        .doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw Exception('Mesaj tapılmadı.');
      }

      final data = snapshot.data()!;
      final reactions = Map<String, dynamic>.from(
        data['reactions'] ?? {},
      );

      if (emoji.isEmpty) {
        reactions.remove(uid);
      } else {
        reactions[uid] = emoji;
      }

      transaction.update(ref, {'reactions': reactions});
    });
  }

  Future<void> pinMessage({
    required String contactUid,
    required String messageId,
  }) async {
    final chatRef =
        _firestore.collection('chats').doc(_chatId(currentUid, contactUid));
    final messageRef = chatRef.collection('messages').doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final chatSnapshot = await transaction.get(chatRef);
      final messageSnapshot = await transaction.get(messageRef);

      if (!chatSnapshot.exists || !messageSnapshot.exists) {
        throw Exception('Mesaj tapılmadı.');
      }

      final previousId = chatSnapshot.data()?['pinnedMessageId'];
      DocumentSnapshot<Map<String, dynamic>>? previousSnapshot;

      if (previousId is String &&
          previousId.isNotEmpty &&
          previousId != messageId) {
        previousSnapshot = await transaction.get(
          chatRef.collection('messages').doc(previousId),
        );
      }

      if (previousSnapshot != null && previousSnapshot.exists) {
        transaction.update(previousSnapshot.reference, {'isPinned': false});
      }

      final currentlyPinned = messageSnapshot.data()?['isPinned'] == true;

      if (currentlyPinned) {
        transaction.update(messageRef, {'isPinned': false});
        transaction.update(chatRef, {'pinnedMessageId': FieldValue.delete()});
      } else {
        transaction.update(messageRef, {'isPinned': true});
        transaction.update(chatRef, {'pinnedMessageId': messageId});
      }
    });
  }

  Future<void> deleteMessage({
    required String contactUid,
    required String messageId,
  }) async {
    final ref = _firestore
        .collection('chats')
        .doc(_chatId(currentUid, contactUid))
        .collection('messages')
        .doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw Exception('Mesaj tapılmadı.');
      }

      if (snapshot.data()?['senderId'] != currentUid) {
        throw Exception('Yalnız öz mesajını hamı üçün silə bilərsən.');
      }

      transaction.update(ref, {
        'isDeleted': true,
        'text': 'Bu mesaj silinib.',
        'fileUrl': FieldValue.delete(),
      });
    });
  }

  Future<void> deleteMessageForMe({
    required String contactUid,
    required String messageId,
  }) async {
    final ref = _firestore
        .collection('chats')
        .doc(_chatId(currentUid, contactUid))
        .collection('messages')
        .doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw Exception('Mesaj tapılmadı.');
      }

      final hidden = List<String>.from(
        snapshot.data()?['deletedFor'] ?? const [],
      );

      if (!hidden.contains(currentUid)) {
        transaction.update(ref, {
          'deletedFor': FieldValue.arrayUnion([currentUid]),
        });
      }
    });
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

          final profile =
              await _firestore.collection('publicProfiles').doc(otherUid).get();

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

        final timeA = dateA is Timestamp ? dateA.millisecondsSinceEpoch : 0;
        final timeB = dateB is Timestamp ? dateB.millisecondsSinceEpoch : 0;

        return timeB.compareTo(timeA);
      });

      return result;
    });
  }
}
