import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/backend_callable.dart';
import '../../../core/services/local_store.dart';
import '../../auth/domain/app_user.dart';
import '../../../core/enums/user_role.dart';
import '../jobs.dart';

class FirestoreJobRepository extends JobRepository {
  FirestoreJobRepository(this.db, this.backend, LocalStore store)
      : super(store);

  final FirebaseFirestore db;
  final BackendCallable backend;
  List<Job> _cache = const [];

  @override
  List<Job> getAll() => List.of(_cache);

  @override
  Stream<List<Job>> watchFor(AppUser user) {
    Query<Map<String, dynamic>> query = db.collection('jobs');
    if (user.role == UserRole.client) {
      query = query.where('ownerId', isEqualTo: user.id);
    } else if (user.role == UserRole.master) {
      query = query.where('masterId', isEqualTo: user.id);
    }
    return query.snapshots().map((snapshot) {
      _cache = [
        for (final doc in snapshot.docs)
          Job.fromJson({...doc.data(), 'id': doc.id}),
      ];
      return getAll();
    });
  }

  @override
  Future<void> save(Job job) async {
    await backend('saveJob', job.toJson());
  }

  @override
  Future<List<Job>> busyForDay(DateTime day) async {
    final key =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    final docs =
        (await db.collection('slots').where('day', isEqualTo: key).get()).docs;
    return [
      for (final doc in docs)
        for (final raw in (doc.data()['busy'] as List? ?? const []))
          Job(
            id: raw['jobId'] as String,
            ownerId: '',
            car: '',
            service: '',
            date: DateTime.fromMillisecondsSinceEpoch(raw['from'] as int),
            duration: ((raw['to'] as int) - (raw['from'] as int)) ~/ 60000,
            master: doc.data()['masterName'] as String,
            masterId: doc.data()['masterId'] as String,
          ),
    ];
  }
}
