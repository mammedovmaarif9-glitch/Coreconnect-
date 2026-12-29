import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GroupService {
  GroupService._();

  static final GroupService instance = GroupService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Əvvəlcə hesaba daxil olmalısan.');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('groups');

  Future<String> createGroup({
    required String name,
    required List<String> memberUids,
  }) async {
    final uid = currentUid;
    final cleanedName = name.trim();

    if (cleanedName.isEmpty) {
      throw Exception('Qrupun adını daxil et.');
    }

    if (cleanedName.length > 60) {
      throw Exception('Qrup adı 60 simvoldan çox ola bilməz.');
    }

    final members = <String>{uid, ...memberUids}.toList()..sort();

    if (members.length < 2) {
      throw Exception('Qrupda ən azı 2 üzv olmalıdır.');
    }

    if (members.length > 100) {
      throw Exception('Qrupda ən çox 100 üzv ola bilər.');
    }

    final groupRef = _groups.doc();

    await groupRef.set({
      'name': cleanedName,
      'createdBy': uid,
      'members': members,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastMessage': '',
      'lastSenderId': '',
    });

    return groupRef.id;
  }

  Stream<List<Map<String, dynamic>>> watchGroups() {
    final uid = currentUid;

    return _groups
        .where('members', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      final groups = snapshot.docs.map((doc) {
        return {...doc.data(), 'groupId': doc.id};
      }).toList();

      groups.sort((a, b) {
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

      return groups;
    });
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String groupId) {
    final uid = currentUid;
    final groupRef = _groups.doc(groupId);

    return groupRef.snapshots().asyncExpand((groupSnapshot) {
      if (!groupSnapshot.exists) {
        return Stream.value(<Map<String, dynamic>>[]);
      }

      final members =
          List<String>.from(groupSnapshot.data()?['members'] ?? []);

      if (!members.contains(uid)) {
        return Stream.error(
          Exception('Bu qrupa giriş icazən yoxdur.'),
        );
      }

      return groupRef
          .collection('messages')
          .orderBy('createdAt')
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          return {...doc.data(), 'id': doc.id};
        }).toList();
      });
    });
  }

  Future<void> sendAudioMessage({
    required String groupId,
    required String audioData,
  }) async {
    final uid = currentUid;
    if (audioData.isEmpty) return;

    final groupRef = _groups.doc(groupId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);
      if (!snapshot.exists) throw Exception('Qrup tapılmadı.');

      final members = List<String>.from(snapshot.data()?['members'] ?? []);
      if (!members.contains(uid)) {
        throw Exception('Bu qrupa mesaj göndərmək icazən yoxdur.');
      }

      final messageRef = groupRef.collection('messages').doc();
      transaction.set(messageRef, {
        'senderId': uid,
        'text': '',
        'type': 'audio',
        'fileUrl': audioData,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
      transaction.update(groupRef, {
        'lastMessage': '🎤 Səsli mesaj',
        'lastSenderId': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> sendMessage({
    required String groupId,
    required String text,
  }) async {
    final uid = currentUid;
    final cleanedText = text.trim();

    if (cleanedText.isEmpty) return;

    final groupRef = _groups.doc(groupId);
    final messageRef = groupRef.collection('messages').doc();

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(groupRef);

      if (!groupSnapshot.exists) {
        throw Exception('Qrup tapılmadı.');
      }

      final members =
          List<String>.from(groupSnapshot.data()?['members'] ?? []);

      if (!members.contains(uid)) {
        throw Exception('Bu qrupa mesaj göndərmək icazən yoxdur.');
      }

      transaction.set(messageRef, {
        'senderId': uid,
        'text': cleanedText,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      transaction.update(groupRef, {
        'lastMessage': cleanedText,
        'lastSenderId': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteGroupMessage({
    required String groupId,
    required String messageId,
  }) async {
    final uid = currentUid;
    final groupRef = _groups.doc(groupId);
    final messageRef = groupRef.collection('messages').doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(groupRef);
      final messageSnapshot = await transaction.get(messageRef);

      if (!groupSnapshot.exists || !messageSnapshot.exists) {
        throw Exception('Mesaj tapılmadı.');
      }

      final members =
          List<String>.from(groupSnapshot.data()?['members'] ?? []);

      if (!members.contains(uid)) {
        throw Exception('Bu qrupa giriş icazən yoxdur.');
      }

      if (messageSnapshot.data()?['senderId'] != uid) {
        throw Exception('Yalnız öz mesajını silə bilərsən.');
      }

      transaction.delete(messageRef);
    });
  }

  Future<void> renameGroup({
    required String groupId,
    required String name,
  }) async {
    final uid = currentUid;
    final cleanedName = name.trim();

    if (cleanedName.isEmpty) {
      throw Exception('Qrup adını daxil et.');
    }

    if (cleanedName.length > 60) {
      throw Exception('Qrup adı 60 simvoldan çox ola bilməz.');
    }

    final groupRef = _groups.doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);

      if (!snapshot.exists) {
        throw Exception('Qrup tapılmadı.');
      }

      if (snapshot.data()?['createdBy'] != uid) {
        throw Exception('Yalnız qrup yaradıcısı adı dəyişə bilər.');
      }

      transaction.update(groupRef, {
        'name': cleanedName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
