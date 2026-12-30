import 'package:equatable/equatable.dart';

import '../../../core/enums/service_category.dart';

class DaySchedule extends Equatable {
  const DaySchedule({
    required this.fromMin,
    required this.toMin,
    this.breakFromMin,
    this.breakToMin,
  });

  final int fromMin;
  final int toMin;
  final int? breakFromMin;
  final int? breakToMin;

  static String _fmt(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get hoursLabel => '${_fmt(fromMin)}–${_fmt(toMin)}';
  String? get breakLabel => breakFromMin != null && breakToMin != null
      ? '${_fmt(breakFromMin!)}–${_fmt(breakToMin!)}'
      : null;

  @override
  List<Object?> get props => [fromMin, toMin, breakFromMin, breakToMin];
}

class Master extends Equatable {
  const Master({
    required this.id,
    required this.name,
    required this.specializations,
    required this.schedule,
    this.avatarAsset,
    this.ratingAvg = 4.9,
    this.ratingCount = 0,
    this.experienceYears = 5,
    this.isActive = true,
  });

  final String id;
  final String name;
  final List<ServiceCategory> specializations;

  /// Map from `DateTime.weekday` (1=Mon .. 7=Sun) to DaySchedule (null = day off).
  final Map<int, DaySchedule?> schedule;
  final String? avatarAsset;
  final double ratingAvg;
  final int ratingCount;
  final int experienceYears;
  final bool isActive;

  bool supportsCategories(Iterable<ServiceCategory> categories) =>
      categories.isEmpty ||
      categories.every((c) => specializations.contains(c));

  DaySchedule? scheduleForDay(DateTime day) => schedule[day.weekday];

  @override
  List<Object?> get props => [
        id,
        name,
        specializations,
        schedule,
        avatarAsset,
        ratingAvg,
        ratingCount,
        experienceYears,
        isActive,
      ];
}

const defaultWeekdaySchedule = DaySchedule(
  fromMin: 9 * 60,
  toMin: 18 * 60,
  breakFromMin: 13 * 60,
  breakToMin: 14 * 60,
);

const defaultSaturdaySchedule = DaySchedule(
  fromMin: 10 * 60,
  toMin: 16 * 60,
  breakFromMin: 13 * 60,
  breakToMin: 13 * 60 + 30,
);

final demoMasters = <Master>[
  const Master(
    id: 'm1',
    name: 'Азамат',
    avatarAsset: 'assets/avatar2.png',
    specializations: [
      ServiceCategory.maintenance,
      ServiceCategory.diagnostics,
      ServiceCategory.engine,
      ServiceCategory.brakes,
    ],
    schedule: {
      DateTime.monday: defaultWeekdaySchedule,
      DateTime.tuesday: defaultWeekdaySchedule,
      DateTime.wednesday: defaultWeekdaySchedule,
      DateTime.thursday: defaultWeekdaySchedule,
      DateTime.friday: defaultWeekdaySchedule,
      DateTime.saturday: defaultSaturdaySchedule,
      DateTime.sunday: null,
    },
    ratingAvg: 4.9,
    ratingCount: 38,
    experienceYears: 8,
  ),
  const Master(
    id: 'm2',
    name: 'Бакыт',
    avatarAsset: 'assets/avatar1.png',
    specializations: [
      ServiceCategory.maintenance,
      ServiceCategory.suspension,
      ServiceCategory.brakes,
      ServiceCategory.tires,
      ServiceCategory.electrics,
      ServiceCategory.body,
    ],
    schedule: {
      DateTime.monday: defaultWeekdaySchedule,
      DateTime.tuesday: defaultWeekdaySchedule,
      DateTime.wednesday: defaultWeekdaySchedule,
      DateTime.thursday: defaultWeekdaySchedule,
      DateTime.friday: defaultWeekdaySchedule,
      DateTime.saturday: null,
      DateTime.sunday: null,
    },
    ratingAvg: 4.8,
    ratingCount: 24,
    experienceYears: 6,
  ),
];

abstract class MasterRepository {
  Future<void> refresh();
  List<Master> getAll();
  Master? getById(String id);
  Master? getByName(String name);
}

class DemoMasterRepository implements MasterRepository {
  const DemoMasterRepository();

  @override
  Future<void> refresh() async {}

  @override
  List<Master> getAll() => demoMasters;

  @override
  Master? getById(String id) {
    for (final m in demoMasters) {
      if (m.id == id) return m;
    }
    return null;
  }

  @override
  Master? getByName(String name) {
    for (final m in demoMasters) {
      if (m.name == name) return m;
    }
    return null;
  }
}
