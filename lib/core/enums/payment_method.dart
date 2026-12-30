import 'package:flutter/material.dart';

enum PaymentMethod {
  cash('Наличные', Icons.payments_outlined),
  card('Карта', Icons.credit_card_outlined),
  transfer('Перевод', Icons.account_balance_outlined);

  const PaymentMethod(this.title, this.icon);
  final String title;
  final IconData icon;

  static PaymentMethod fromString(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => cash);
}
