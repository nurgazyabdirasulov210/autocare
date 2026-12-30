import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

Future<void> initializeBackend() async {
  if (!kIsWeb) {
    await Firebase.initializeApp();
    return;
  }
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  const bucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  if ([apiKey, appId, projectId, senderId, authDomain].any((v) => v.isEmpty)) {
    throw StateError('Для Web укажите параметры Firebase через --dart-define.');
  }
  await Firebase.initializeApp(
      options: const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    projectId: projectId,
    messagingSenderId: senderId,
    authDomain: authDomain,
    storageBucket: bucket,
  ));
}
