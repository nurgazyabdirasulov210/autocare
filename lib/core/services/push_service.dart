import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PushService {
  PushService(this.db);
  final FirebaseFirestore db;
  final messenger = GlobalKey<ScaffoldMessengerState>();
  final _opens = StreamController<String>.broadcast();
  Stream<String> get opens => _opens.stream;
  String? _pending;
  String? _token;
  StreamSubscription<String>? _refresh;

  String? takePending() {
    final id = _pending;
    _pending = null;
    return id;
  }

  void _open(RemoteMessage message) {
    if (message.data['route'] == 'garage') {
      _pending = '__garage__';
      _opens.add('__garage__');
      return;
    }
    final id = message.data['id'];
    if (message.data['route'] != 'job' || id is! String) return;
    _pending = id;
    _opens.add(id);
  }

  Future<void> initialize() async {
    if (kIsWeb ||
        ![TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS]
            .contains(defaultTargetPlatform)) {
      return;
    }
    FirebaseMessaging.onMessageOpenedApp.listen(_open);
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null) return;
      messenger.currentState?.showSnackBar(SnackBar(
        content: Text(
            '${notification.title ?? 'AutoCare'}\n${notification.body ?? ''}'),
        action:
            SnackBarAction(label: 'Открыть', onPressed: () => _open(message)),
      ));
    });
    try {
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _open(initial);
    } catch (_) {}
  }

  Future<void> register() async {
    if (kIsWeb ||
        ![TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS]
            .contains(defaultTargetPlatform)) {
      return;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      Future<void> save(String token) async {
        if (FirebaseAuth.instance.currentUser?.uid != uid) return;
        _token = token;
        await db.collection('pushTokens').doc(uid).set({
          'fcmTokens': FieldValue.arrayUnion([token]),
        }, SetOptions(merge: true));
      }

      final token = await messaging.getToken();
      if (token != null) await save(token);
      await _refresh?.cancel();
      _refresh = messaging.onTokenRefresh.listen((token) {
        save(token).catchError((Object _) {});
      });
    } catch (_) {
      // Notification setup must not prevent sign-in.
    }
  }

  Future<void> unregister() async {
    await _refresh?.cancel();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && _token != null) {
      try {
        await db.collection('pushTokens').doc(uid).set({
          'fcmTokens': FieldValue.arrayRemove([_token]),
        }, SetOptions(merge: true));
      } catch (_) {}
    }
    _token = null;
  }
}
