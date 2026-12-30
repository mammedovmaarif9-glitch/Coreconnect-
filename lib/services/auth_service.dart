import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'profile_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool get isAuthenticated => _auth.currentUser != null;

  String? get currentUserId => _auth.currentUser?.uid;

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      return false;
    }

    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await ProfileService.instance.ensureProfile();

    return true;
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    if (username.trim().isEmpty ||
        email.trim().isEmpty ||
        password.isEmpty) {
      return false;
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('İstifadəçi hesabı yaradılmadı.');
    }

    await user.updateDisplayName(username.trim());

    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'username': username.trim(),
      'email': email.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'photoUrl': null,
      'phoneNumber': null,
      'isOnline': false,
    });

    await ProfileService.instance.ensureProfile();

    return true;
  }

  Future<void> logout() async {
    final user = _auth.currentUser;

    if (user != null) {
      try {
        final userRef = _firestore.collection('users').doc(user.uid);
        final snapshot = await userRef.get();
        final token = snapshot.data()?['fcmToken'] as String?;

        if (token != null && token.isNotEmpty) {
          await userRef.set({
            'fcmTokens': FieldValue.arrayRemove([token]),
            'fcmToken': FieldValue.delete(),
          }, SetOptions(merge: true));
        }
      } catch (e) {
        debugPrint('FCM token cleanup error: $e');
      }
    }

    await _auth.signOut();
  }
}
