import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'user_dto.dart';

class AuthDataSource {
  AuthDataSource(this.auth, this.db);

  final FirebaseAuth auth;
  final FirebaseFirestore db;
  ConfirmationResult? _webConfirmation;

  Future<UserDto?> currentUser() async {
    final user = auth.currentUser;
    if (user == null) return null;
    final ref = db.collection('users').doc(user.uid);
    final snapshot = await ref.get();
    if (snapshot.exists) {
      return UserDto.fromJson(user.uid, snapshot.data()!);
    }
    final data = {
      'name': user.displayName ?? '',
      'phone': user.phoneNumber ?? '',
      'role': 'client',
    };
    await ref.set(data);
    return UserDto.fromJson(user.uid, data);
  }

  Future<void> signIn(String email, String password) =>
      auth.signInWithEmailAndPassword(email: email, password: password);

  Future<void> register(String email, String password) =>
      auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> signInWithGoogle() => kIsWeb
      ? auth.signInWithPopup(GoogleAuthProvider()).then((_) {})
      : auth.signInWithProvider(GoogleAuthProvider()).then((_) {});

  Future<String> sendCode(String phone) async {
    if (kIsWeb) {
      _webConfirmation = await auth.signInWithPhoneNumber(phone);
      return _webConfirmation!.verificationId;
    }
    final completer = Completer<String>();
    await auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (credential) async {
        await auth.signInWithCredential(credential);
        if (!completer.isCompleted) completer.complete('');
      },
      verificationFailed: (error) {
        if (!completer.isCompleted) completer.completeError(error);
      },
      codeSent: (id, _) {
        if (!completer.isCompleted) completer.complete(id);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
    return completer.future;
  }

  Future<void> verifyCode(String id, String code) async {
    if (kIsWeb) {
      final confirmation = _webConfirmation;
      if (confirmation == null || confirmation.verificationId != id) {
        throw StateError('Запросите код повторно');
      }
      await confirmation.confirm(code);
      _webConfirmation = null;
      return;
    }
    await auth.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code));
  }

  Future<void> signOut() => auth.signOut();
}
