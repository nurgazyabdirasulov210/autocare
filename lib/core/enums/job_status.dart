import 'package:flutter/material.dart';

enum JobStatus {
  booked('Записан', Colors.blueGrey, Icons.event, 0),
  confirmed('Запись подтверждена', Colors.blue, Icons.check_circle_outline, 1),
  inDiagnostics('Диагностика', Colors.indigo, Icons.search, 2),
  waitingApproval('Ждёт согласования сметы', Colors.orange, Icons.receipt_long, 3),
  inProgress('В ремонте', Colors.teal, Icons.build_outlined, 4),
  waitingParts('Ждём запчасти', Colors.brown, Icons.inventory_2_outlined, 4),
  ready('Готов, можно забирать', Colors.green, Icons.directions_car, 5),
  completed('Выдан клиенту', Colors.grey, Icons.done_all, 6),
  cancelled('Отменён', Colors.red, Icons.close, -1);

  const JobStatus(this.title, this.color, this.icon, this.stepIndex);
  final String title;
  final Color color;
  final IconData icon;
  final int stepIndex;

  static JobStatus fromString(String? value) =>
      values.firstWhere((s) => s.name == value, orElse: () => booked);

  static const timelineSteps = [
    booked,
    confirmed,
    inDiagnostics,
    waitingApproval,
    inProgress,
    ready,
    completed,
  ];

  List<JobStatus> get allowed => switch (this) {
        booked => [confirmed, cancelled],
        confirmed => [inDiagnostics, cancelled],
        inDiagnostics => [waitingApproval, inProgress, cancelled],
        waitingApproval => [inProgress, cancelled],
        inProgress => [waitingParts, ready, waitingApproval],
        waitingParts => [inProgress],
        ready => [completed],
        completed || cancelled => [],
      };

  bool get canCancel => allowed.contains(cancelled);
  bool get isActive => this != completed && this != cancelled;
}
