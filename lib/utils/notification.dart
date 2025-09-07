// lib/utils/notification.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../constants/firestore_paths.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  StreamSubscription<QuerySnapshot>? _notifListenerSub;
  String? _listeningUid;

  Future<void> init() async {
    // Initialize flutter_local_notifications
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _local.initialize(const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: (details) {
      // handle tap
    });

    // Request permissions for FCM (useful if we'll use FCM later)
    await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true);

    // Foreground FCM handler (if you later send FCM via server)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final nt = message.notification;
      if (nt != null) {
        showLocalNotification(nt.title ?? 'MEON', nt.body ?? '');
      }
    });
  }

  Future<void> showLocalNotification(String title, String body, {String? payload}) async {
    const android = AndroidNotificationDetails('meon_channel', 'MEON', importance: Importance.max, priority: Priority.high);
    const ios = DarwinNotificationDetails();
    const details = NotificationDetails(android: android, iOS: ios);
    await _local.show(0, title, body, details, payload: payload);
  }

  /// Start listening to user's notifications collection.
  /// Keeps a single Firestore listener per user (very low battery).
  void startListeningToUserNotifications(String uid) {
    if (_listeningUid == uid) return;
    stopListening();
    _listeningUid = uid;

    final coll = FirestorePaths.userNotifications(uid).orderBy('timestamp', descending: true).limit(20);
    _notifListenerSub = coll.snapshots().listen((snapshot) {
      for (final dc in snapshot.docChanges) {
        if (dc.type == DocumentChangeType.added) {
          final data = dc.doc.data() as Map<String, dynamic>? ?? {};
          final title = data['title'] ?? 'MEON';
          final body = data['body'] ?? 'You have a notification';
          showLocalNotification(title, body);
          // Optionally mark read/delete to avoid duplicate notifications:
          // dc.doc.reference.update({'read': true});
        }
      }
    });
  }

  void stopListening() {
    _notifListenerSub?.cancel();
    _notifListenerSub = null;
    _listeningUid = null;
  }
}
