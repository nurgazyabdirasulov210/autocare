import 'package:flutter/material.dart';

enum ServiceCategory {
  maintenance('ТО', Icons.oil_barrel_outlined),
  diagnostics('Диагностика', Icons.manage_search),
  engine('Двигатель', Icons.settings_outlined),
  suspension('Ходовая', Icons.precision_manufacturing_outlined),
  brakes('Тормоза', Icons.disc_full_outlined),
  electrics('Электрика', Icons.electrical_services_outlined),
  body('Кузов', Icons.auto_awesome_outlined),
  tires('Шиномонтаж', Icons.tire_repair_outlined);

  const ServiceCategory(this.title, this.icon);
  final String title;
  final IconData icon;

  static ServiceCategory fromString(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => maintenance);
}
