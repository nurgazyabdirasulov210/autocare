import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/app_strings.dart';
import '../../../core/base/result.dart';
import '../../../core/enums/service_category.dart';
import '../domain/services.dart';

class ServiceRepositoryImpl implements ServiceRepository {
  ServiceRepositoryImpl(this.db);
  final FirebaseFirestore db;

  @override
  Future<void> save(Service s, String? oldTitle) async {
    if (oldTitle != null && oldTitle != s.title) await delete(oldTitle);
    await db.collection('services').doc(s.title).set({
      'title': s.title,
      'category': s.category.name,
      'priceFrom': s.priceFrom,
      'durationMin': s.durationMin,
      'description': s.description,
      'masterIds': s.masterIds,
      'remindKm': s.remindKm,
      'remindMonths': s.remindMonths,
    });
  }

  @override
  Future<void> delete(String title) =>
      db.collection('services').doc(title).delete();

  @override
  Future<Result<List<Service>>> getAll() async {
    try {
      final docs = (await db.collection('services').get()).docs;
      return Ok([
        for (final d in docs)
          Service(
            d['title'] as String,
            ServiceCategory.fromString(d['category'] as String?),
            d['priceFrom'] as int,
            d['durationMin'] as int,
            description: d.data()['description'] as String? ?? '',
            masterIds:
                List<String>.from(d.data()['masterIds'] as List? ?? const []),
            remindKm: d.data()['remindKm'] as int?,
            remindMonths: d.data()['remindMonths'] as int?,
          ),
      ]);
    } catch (_) {
      return const Err(Failure(AppStrings.error));
    }
  }
}
