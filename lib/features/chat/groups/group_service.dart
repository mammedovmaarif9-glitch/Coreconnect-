import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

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

  CollectionReference<Map<String, dynamic>> get _groupInvites =>
      _firestore.collection('group_invites');

  /// Admin və ya qrup yaradıcısı üçün 24 saatlıq dəvət kodu yaradır.
  Future<String> createGroupInviteCode({
    required String groupId,
  }) async {
    final uid = currentUid;
    final groupRef = _groups.doc(groupId);
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();

    for (var attempt = 0; attempt < 10; attempt++) {
      final code = List.generate(
        8,
        (_) => alphabet[random.nextInt(alphabet.length)],
      ).join();

      final inviteRef = _groupInvites.doc(code);

      try {
        await _firestore.runTransaction((tx) async {
          final groupSnapshot = await tx.get(groupRef);
          final inviteSnapshot = await tx.get(inviteRef);

          if (!groupSnapshot.exists) {
            throw Exception('Qrup tapılmadı.');
          }

          final data = groupSnapshot.data()!;
          final creator = data['createdBy']?.toString() ?? '';
          final admins = List<String>.from(data['admins'] ?? [creator]);

          if (uid != creator && !admins.contains(uid)) {
            throw Exception('Dəvət kodunu yalnız admin yarada bilər.');
          }

          if (inviteSnapshot.exists) {
            throw Exception('INVITE_CODE_COLLISION');
          }

          tx.set(inviteRef, {
            'groupId': groupId,
            'createdBy': uid,
            'createdAt': FieldValue.serverTimestamp(),
            'expiresAt': Timestamp.fromDate(
              DateTime.now().add(const Duration(hours: 24)),
            ),
            'useCount': 0,
          });
        });

        return code;
      } catch (e) {
        if (e.toString().contains('INVITE_CODE_COLLISION')) {
          continue;
        }
        rethrow;
      }
    }

    throw Exception('Dəvət kodu yaratmaq mümkün olmadı. Yenidən cəhd et.');
  }

  /// Etibarlı dəvət kodu ilə istifadəçini qrupa qoşur.
  Future<void> joinGroupByInviteCode({
    required String inviteCode,
  }) async {
    final uid = currentUid;
    final code = inviteCode.trim().toUpperCase();

    if (!RegExp(r'^[A-Z0-9]{8}$').hasMatch(code)) {
      throw Exception('Dəvət kodu düzgün deyil.');
    }

    final inviteRef = _groupInvites.doc(code);
    final inviteSnapshot = await inviteRef.get();

    if (!inviteSnapshot.exists) {
      throw Exception('Dəvət kodu tapılmadı.');
    }

    final inviteData = inviteSnapshot.data()!;
    final groupId = inviteData['groupId']?.toString() ?? '';
    final expiresAt = inviteData['expiresAt'];

    if (groupId.isEmpty || expiresAt is! Timestamp) {
      throw Exception('Dəvət kodu etibarsızdır.');
    }

    if (!expiresAt.toDate().isAfter(DateTime.now())) {
      throw Exception('Dəvət kodunun müddəti bitib.');
    }

    final groupRef = _groups.doc(groupId);
    final batch = _firestore.batch();

    batch.update(groupRef, {
      'members': FieldValue.arrayUnion([uid]),
      'updatedAt': FieldValue.serverTimestamp(),
      'joinInviteCode': code,
    });

    batch.update(inviteRef, {
      'useCount': FieldValue.increment(1),
    });

    await batch.commit();
  }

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
      'admins': [uid],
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

        final timeA = dateA is Timestamp ? dateA.millisecondsSinceEpoch : 0;
        final timeB = dateB is Timestamp ? dateB.millisecondsSinceEpoch : 0;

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

      final members = List<String>.from(groupSnapshot.data()?['members'] ?? []);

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

      final members = List<String>.from(groupSnapshot.data()?['members'] ?? []);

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

  Future<void> addGroupMember({
    required String groupId,
    required String memberUid,
  }) async {
    final uid = currentUid;
    final target = memberUid.trim();
    if (target.isEmpty) throw Exception('UID boş ola bilməz.');

    final ref = _groups.doc(groupId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Qrup tapılmadı.');
      final data = snap.data()!;
      final creator = data['createdBy']?.toString() ?? '';
      final admins = List<String>.from(data['admins'] ?? [creator]);
      final members = List<String>.from(data['members'] ?? []);

      if (uid != creator && !admins.contains(uid)) {
        throw Exception('Yalnız admin üzv əlavə edə bilər.');
      }
      if (members.contains(target)) {
        throw Exception('Bu istifadəçi artıq qrupdadır.');
      }
      if (members.length >= 100) {
        throw Exception('Qrupda ən çox 100 üzv ola bilər.');
      }

      members.add(target);
      tx.update(ref, {
        'members': members,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> removeGroupMember({
    required String groupId,
    required String memberUid,
  }) async {
    final uid = currentUid;
    final ref = _groups.doc(groupId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Qrup tapılmadı.');
      final data = snap.data()!;
      final creator = data['createdBy']?.toString() ?? '';
      final admins = List<String>.from(data['admins'] ?? [creator]);
      final members = List<String>.from(data['members'] ?? []);

      if (memberUid == creator) {
        throw Exception('Qrup yaradıcısını çıxarmaq olmaz.');
      }
      if (uid != creator && !admins.contains(uid)) {
        throw Exception('Bu əməliyyat üçün admin icazəsi lazımdır.');
      }
      if (admins.contains(memberUid) && uid != creator) {
        throw Exception('Admini yalnız qrup yaradıcısı çıxara bilər.');
      }
      if (!members.contains(memberUid)) throw Exception('Üzv tapılmadı.');

      members.remove(memberUid);
      admins.remove(memberUid);
      tx.update(ref, {
        'members': members,
        'admins': admins,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> setGroupAdmin({
    required String groupId,
    required String memberUid,
    required bool makeAdmin,
  }) async {
    final uid = currentUid;
    final ref = _groups.doc(groupId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Qrup tapılmadı.');
      final data = snap.data()!;
      final creator = data['createdBy']?.toString() ?? '';

      if (uid != creator) {
        throw Exception('Admin statusunu yalnız qrup yaradıcısı dəyişə bilər.');
      }
      if (memberUid == creator) {
        throw Exception('Yaradıcı statusu dəyişdirilə bilməz.');
      }

      final members = List<String>.from(data['members'] ?? []);
      final admins = List<String>.from(data['admins'] ?? [creator]);
      if (!members.contains(memberUid)) {
        throw Exception('İstifadəçi qrup üzvü deyil.');
      }

      if (makeAdmin) {
        if (!admins.contains(memberUid)) admins.add(memberUid);
      } else {
        admins.remove(memberUid);
      }

      if (!admins.contains(creator)) admins.add(creator);
      tx.update(ref, {
        'admins': admins,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> pinGroupMessage({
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

      if (groupSnapshot.data()?['createdBy'] != uid) {
        throw Exception('Mesajı yalnız qrup yaradıcısı bərkidə bilər.');
      }

      final previousId = groupSnapshot.data()?['pinnedMessageId'];
      DocumentSnapshot<Map<String, dynamic>>? previousSnapshot;

      if (previousId is String &&
          previousId.isNotEmpty &&
          previousId != messageId) {
        previousSnapshot = await transaction.get(
          groupRef.collection('messages').doc(previousId),
        );
      }

      if (previousSnapshot != null && previousSnapshot.exists) {
        transaction.update(previousSnapshot.reference, {'isPinned': false});
      }

      final currentlyPinned = messageSnapshot.data()?['isPinned'] == true;

      if (currentlyPinned) {
        transaction.update(messageRef, {'isPinned': false});
        transaction.update(groupRef, {'pinnedMessageId': FieldValue.delete()});
      } else {
        transaction.update(messageRef, {'isPinned': true});
        transaction.update(groupRef, {'pinnedMessageId': messageId});
      }
    });
  }

  Future<void> deleteGroupMessage({
    required String groupId,
    required String messageId,
  }) async {
    final uid = currentUid;
    final messageRef =
        _groups.doc(groupId).collection('messages').doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(messageRef);

      if (!snapshot.exists) {
        throw Exception('Mesaj tapılmadı.');
      }

      if (snapshot.data()?['senderId'] != uid) {
        throw Exception('Yalnız öz mesajını hamı üçün silə bilərsən.');
      }

      transaction.update(messageRef, {
        'isDeleted': true,
        'text': 'Bu mesaj silinib.',
        'fileUrl': FieldValue.delete(),
      });
    });
  }

  Future<void> deleteGroupMessageForMe({
    required String groupId,
    required String messageId,
  }) async {
    final uid = currentUid;
    final messageRef =
        _groups.doc(groupId).collection('messages').doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(messageRef);

      if (!snapshot.exists) {
        throw Exception('Mesaj tapılmadı.');
      }

      final hidden = List<String>.from(
        snapshot.data()?['deletedFor'] ?? const [],
      );

      if (!hidden.contains(uid)) {
        transaction.update(messageRef, {
          'deletedFor': FieldValue.arrayUnion([uid]),
        });
      }
    });
  }

  Future<void> deleteGroup({required String groupId}) async {
    final uid = currentUid;
    final groupRef = _groups.doc(groupId);
    final group = await groupRef.get();

    if (!group.exists) throw Exception('Qrup tapılmadı.');
    if (group.data()?['createdBy'] != uid) {
      throw Exception('Yalnız qrup yaradıcısı qrupu silə bilər.');
    }

    while (true) {
      final messages = await groupRef.collection('messages').limit(400).get();

      if (messages.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in messages.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    await groupRef.delete();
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
