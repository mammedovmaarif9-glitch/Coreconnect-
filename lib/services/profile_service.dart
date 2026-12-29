import 'dart:math';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ProfileService {
  ProfileService._();

  static final ProfileService instance = ProfileService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Random _random = Random.secure();

  String _generatePublicId() {
    final number = 100000 + _random.nextInt(900000);
    return 'CC-$number';
  }

  bool _isValidPublicId(String? id) {
    return id != null && RegExp(r'^CC-[0-9]{6}$').hasMatch(id);
  }

  Future<String> ensureProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Əvvəlcə hesaba daxil olmalısan.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final publicRef = _firestore.collection('publicProfiles').doc(user.uid);

    final username = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'İstifadəçi');

    final userSnapshot = await userRef.get();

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

    for (int attempt = 0; attempt < 30; attempt++) {
      final candidateId = _generatePublicId();
      final result = await _firestore.runTransaction<String?>(
        (transaction) async {
          final profileSnapshot = await transaction.get(publicRef);

          final profileData = profileSnapshot.data() ?? {};

          final oldId = profileData['publicId'] as String?;

          final publicId = _isValidPublicId(oldId) ? oldId! : candidateId;

          final actualIndexRef =
              _firestore.collection('publicIdIndex').doc(publicId);

          final indexSnapshot = await transaction.get(actualIndexRef);

          if (indexSnapshot.exists) {
            final indexData = indexSnapshot.data();

            if (indexData?['uid'] != user.uid) {
              return null;
            }
          } else {
            transaction.set(actualIndexRef, {
              'uid': user.uid,
            });
          }

          final publicData = {
            'uid': user.uid,
            'publicId': publicId,
            'username': username,
            'photoUrl': user.photoURL,
          };

          if (profileSnapshot.exists) {
            transaction.update(publicRef, publicData);
          } else {
            transaction.set(publicRef, publicData);
          }

          return publicId;
        },
      );

      if (result != null) {
        return result;
      }
    }

    throw Exception(
      'Unikal ID yaratmaq mümkün olmadı. Yenidən cəhd et.',
    );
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

  Future<String> updateProfilePhoto(File imageFile) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('İstifadəçi hesaba daxil olmayıb.');
    }

    await ensureProfile();

    final storageRef = FirebaseStorage.instance
        .ref()
        .child('profile_photos')
        .child(user.uid)
        .child('avatar.jpg');

    final uploadTask = await storageRef.putFile(
      imageFile,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    final photoUrl = await uploadTask.ref.getDownloadURL();

    await user.updatePhotoURL(photoUrl);

    await _firestore.collection('users').doc(user.uid).update({
      'photoUrl': photoUrl,
    });

    await _firestore.collection('publicProfiles').doc(user.uid).update({
      'photoUrl': photoUrl,
    });

    return photoUrl;
  }

  Future<String> getMyPublicId() async {
    return ensureProfile();
  }
}
