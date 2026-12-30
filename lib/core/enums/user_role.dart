import 'package:flutter/material.dart';

enum UserRole {
  client('Клиент', Icons.directions_car, Colors.blue),
  master('Мастер', Icons.build, Colors.orange),
  admin('Администратор', Icons.manage_accounts, Colors.green);

  const UserRole(this.title, this.icon, this.color);

  final String title;
  final IconData icon;
  final Color color;

  static UserRole fromString(String? value) =>
      values.firstWhere((r) => r.name == value, orElse: () => client);
}
