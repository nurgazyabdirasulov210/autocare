import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalStore {
  LocalStore(this.prefs);
  final SharedPreferences prefs;

  List<Map<String, dynamic>> read(String key) => [
        for (final item in jsonDecode(prefs.getString(key) ?? '[]') as List)
          Map<String, dynamic>.from(item as Map),
      ];

  Future<void> write(String key, List<Map<String, dynamic>> list) =>
      prefs.setString(key, jsonEncode(list));
}
