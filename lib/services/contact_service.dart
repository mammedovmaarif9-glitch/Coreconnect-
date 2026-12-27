import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ContactService {
  ContactService._();

  static final ContactService instance = ContactService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Əvvəlcə hesaba daxil olmalısan.');
    }
    return user.uid;
  }

  Future<Map<String, dynamic>?> findByPublicId(String publicId) async {
    final id = publicId.trim().toUpperCase();

    if (id.isEmpty) {
      throw Exception('CC ID daxil et.');
    }

    final indexDoc =
        await _firestore.collection('publicIdIndex').doc(id).get();

    if (!indexDoc.exists) return null;

    final uid = indexDoc.data()?['uid'] as String?;

    if (uid == null || uid.isEmpty) return null;

    if (uid == currentUid) {
      throw Exception('Özünü kontaktlara əlavə edə bilməzsən.');
    }

    final profileDoc =
        await _firestore.collection('publicProfiles').doc(uid).get();

    if (!profileDoc.exists) return null;

    return {
      ...profileDoc.data()!,
      'uid': uid,
    };
  }

  Future<Map<String, dynamic>> addContactByPublicId(
    String publicId,
  ) async {
    final profile = await findByPublicId(publicId);

    if (profile == null) {
      throw Exception('Bu CC ID ilə istifadəçi tapılmadı.');
    }

    final uid = currentUid;
    final contactUid = profile['uid'] as String;

    final contactRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .doc(contactUid);

    final existing = await contactRef.get();

    if (existing.exists) {
      throw Exception('Bu istifadəçi artıq kontaktlarındadır.');
    }

    await contactRef.set({
      'uid': contactUid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return profile;
  }

  Stream<List<Map<String, dynamic>>> watchContacts() {
    final contactsRef = _firestore
        .collection('users')
        .doc(currentUid)
        .collection('contacts');

    return contactsRef.snapshots().asyncMap((snapshot) async {
      final contacts = await Future.wait(
        snapshot.docs.map((contactDoc) async {
          final contactUid = contactDoc.id;

          final profileDoc = await _firestore
              .collection('publicProfiles')
              .doc(contactUid)
              .get();

          if (!profileDoc.exists) return null;

          return {
            ...profileDoc.data()!,
            'uid': contactUid,
          };
        }),
      );

      final result = contacts
          .whereType<Map<String, dynamic>>()
          .toList();

      result.sort((a, b) {
        final nameA = (a['username'] ?? '').toString().toLowerCase();
        final nameB = (b['username'] ?? '').toString().toLowerCase();
        return nameA.compareTo(nameB);
      });

      return result;
    });
  }

  Future<void> removeContact(String contactUid) async {
    await _firestore
        .collection('users')
        .doc(currentUid)
        .collection('contacts')
        .doc(contactUid)
        .delete();
  }
}
