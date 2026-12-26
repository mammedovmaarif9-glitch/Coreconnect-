import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  ProfileService._();

  static final ProfileService instance = ProfileService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _publicId {
    final user = _auth.currentUser;
    if (user == null) throw Exception('İstifadəçi daxil olmayıb.');
    return 'CC-${user.uid}';
  }

  Future<void> ensureProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Əvvəlcə hesaba daxil olmalısan.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final publicRef = _firestore.collection('publicProfiles').doc(user.uid);

    final userSnapshot = await userRef.get();

    final username = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'İstifadəçi');

    if (!userSnapshot.exists) {
      await userRef.set({
        'uid': user.uid,
        'username': username,
        'email': user.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'photoUrl': user.photoURL,
        'phoneNumber': user.phoneNumber,
        'isOnline': false,
      });
    }

    final publicSnapshot = await publicRef.get();

    if (!publicSnapshot.exists) {
      await publicRef.set({
        'uid': user.uid,
        'publicId': _publicId,
        'username': username,
        'photoUrl': user.photoURL,
      });
    }
  }

  Future<Map<String, dynamic>?> getMyProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    await ensureProfile();

    final snapshot = await _firestore.collection('users').doc(user.uid).get();

    return snapshot.data();
  }

  Future<void> updateProfile({
    required String username,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('İstifadəçi hesaba daxil olmayıb.');
    }

    final cleanedName = username.trim();

    if (cleanedName.isEmpty) {
      throw Exception('Profil adı boş ola bilməz.');
    }

    await ensureProfile();

    await user.updateDisplayName(cleanedName);

    await _firestore.collection('users').doc(user.uid).update({
      'username': cleanedName,
    });

    await _firestore.collection('publicProfiles').doc(user.uid).update({
      'username': cleanedName,
    });
  }

  Future<String> getMyPublicId() async {
    await ensureProfile();
    return _publicId;
  }
}
