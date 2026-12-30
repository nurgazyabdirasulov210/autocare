import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/enums/service_category.dart';
import '../domain/master.dart';

class FirestoreMasterRepository implements MasterRepository {
  FirestoreMasterRepository(this.db);
  final FirebaseFirestore db;
  List<Master> _masters = const [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  static const days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  Master _decode(String id, Map<String, dynamic> data) {
    int minutes(String value) {
      final parts = value.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    final schedule = Map<String, dynamic>.from(data['schedule'] as Map? ?? {});
    return Master(
      id: id,
      name: data['name'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
      ratingAvg: (data['ratingAvg'] as num?)?.toDouble() ?? 0,
      ratingCount: data['ratingCount'] as int? ?? 0,
      experienceYears: data['experienceYears'] as int? ?? 0,
      specializations: [
        for (final s in data['specializations'] as List? ?? const [])
          for (final c in ServiceCategory.values)
            if (c.name == s) c,
      ],
      schedule: {
        for (var i = 0; i < days.length; i++)
          i + 1: schedule[days[i]] == null
              ? null
              : DaySchedule(
                  fromMin: minutes(schedule[days[i]]['from'] as String),
                  toMin: minutes(schedule[days[i]]['to'] as String),
                  breakFromMin: schedule[days[i]]['breakFrom'] == null
                      ? null
                      : minutes(schedule[days[i]]['breakFrom'] as String),
                  breakToMin: schedule[days[i]]['breakTo'] == null
                      ? null
                      : minutes(schedule[days[i]]['breakTo'] as String),
                ),
      },
    );
  }

  @override
  Future<void> refresh() async {
    await _subscription?.cancel();
    final query = db.collection('users').where('role', isEqualTo: 'master');
    void update(QuerySnapshot<Map<String, dynamic>> snapshot) {
      _masters = [for (final doc in snapshot.docs) _decode(doc.id, doc.data())];
    }

    update(await query.get());
    _subscription = query.snapshots().listen(update, onError: (Object _) {});
  }

  @override
  List<Master> getAll() => List.unmodifiable(_masters);

  @override
  Master? getById(String id) => _masters.where((m) => m.id == id).firstOrNull;

  @override
  Master? getByName(String name) =>
      _masters.where((m) => m.name == name).firstOrNull;
}
