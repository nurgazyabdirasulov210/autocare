import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

/// Firebase callable protocol, shared by Android, web and desktop.
class BackendCallable {
  Future<dynamic> call(String name, Map<String, dynamic> data) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) throw StateError('Требуется вход');
    final project = Firebase.app().options.projectId;
    final response = await http
        .post(
          Uri.https('us-central1-$project.cloudfunctions.net', '/$name'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token'
          },
          body: jsonEncode({'data': data}),
        )
        .timeout(const Duration(seconds: 45));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400 || body.containsKey('error')) {
      throw StateError(
          (body['error'] as Map?)?['message'] as String? ?? 'Ошибка сервера');
    }
    return body['result'];
  }
}
