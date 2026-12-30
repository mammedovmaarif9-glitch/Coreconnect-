import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'app/app.dart';

final FlutterLocalNotificationsPlugin localNotifications =
    FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel notificationChannel =
    AndroidNotificationChannel(
  'coreconnect_messages',
  'Core Connect bildirişləri',
  description: 'Mesajlar və zənglər üçün bildirişlər',
  importance: Importance.max,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

Future<void> _saveDeviceToken(String token, String uid) async {
  await FirebaseFirestore.instance.collection('users').doc(uid).set({
    'fcmTokens': FieldValue.arrayUnion([token]),
    'fcmToken': token,
  }, SetOptions(merge: true));
}

Future<void> setupNotifications() async {
  final messaging = FirebaseMessaging.instance;

  messaging.onRegistered.listen((token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await _saveDeviceToken(token, user.uid);
    } catch (e) {
      debugPrint('FCM token save error: $e');
    }
  });

  FirebaseAuth.instance.authStateChanges().listen((user) async {
    if (user == null) return;
    try {
      await messaging.register();
    } catch (e) {
      debugPrint('FCM registration error: $e');
    }
  });

  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initializationSettings =
      InitializationSettings(android: androidSettings);

  await localNotifications.initialize(settings: initializationSettings);

  await localNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(notificationChannel);

  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await localNotifications.show(
      id: message.hashCode,
      title: notification.title ?? 'Core Connect',
      body: notification.body ?? '',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'coreconnect_messages',
          'Core Connect bildirişləri',
          channelDescription: 'Mesajlar və zənglər üçün bildirişlər',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  await setupNotifications();

  runApp(const CoreConnectApp());
}
