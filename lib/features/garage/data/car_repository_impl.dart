import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/app_strings.dart';
import '../../../core/base/pagination.dart';
import '../../../core/base/result.dart';
import '../../../core/enums/car_enums.dart';
import '../domain/car.dart';
import '../domain/car_repository.dart';

class CarRepositoryImpl implements CarRepository {
  CarRepositoryImpl(this.db);
  final FirebaseFirestore db;

  static const _limit = 20;

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on FirebaseException catch (e) {
      return Err(Failure(e.message ?? AppStrings.error));
    } catch (_) {
      return const Err(Failure(AppStrings.error));
    }
  }

  Car _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final j = doc.data()!;
    return Car(
      id: doc.id,
      ownerId: j['ownerId'] as String? ?? '',
      brand: j['brand'] as String? ?? '',
      model: j['model'] as String? ?? '',
      year: j['year'] as int? ?? DateTime.now().year,
      plate: j['plate'] as String? ?? '',
      vin: j['vin'] as String? ?? '',
      fuel: FuelType.fromString(j['fuel'] as String?),
      gearbox: Gearbox.fromString(j['gearbox'] as String?),
      mileage: j['mileage'] as int? ?? 0,
      photoBase64: j['photoUrl'] as String?,
      nextServiceKm: j['nextServiceKm'] as int?,
      nextServiceDate: (j['nextServiceDate'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Future<Result<PageData<Car>>> getPage(String ownerId, Object? cursor) =>
      _guard(() async {
        var query = db
            .collection('cars')
            .where('ownerId', isEqualTo: ownerId)
            .orderBy('createdAt', descending: true)
            .limit(_limit);
        if (cursor is DocumentSnapshot) {
          query = query.startAfterDocument(cursor);
        }
        final docs = (await query.get()).docs;
        return PageData(docs.map(_fromDoc).toList(),
            docs.isEmpty ? null : docs.last, docs.length == _limit);
      });

  @override
  Future<Result<Map<String, List<String>>>> getBrands() => _guard(() async {
        final docs = (await db.collection('brands').get()).docs;
        return {
          for (final d in docs)
            d['name'] as String: List<String>.from(d['models'] as List),
        };
      });

  @override
  Future<Result<void>> save(Car car) => _guard(() async {
        final isNew = car.id.isEmpty;
        final ref = db.collection('cars').doc(isNew ? null : car.id);
        final batch = db.batch();
        batch.set(
            ref,
            {
              'ownerId': car.ownerId,
              'brand': car.brand,
              'model': car.model,
              'year': car.year,
              'plate': car.plate,
              'vin': car.vin,
              'fuel': car.fuel.name,
              'gearbox': car.gearbox.name,
              'mileage': car.mileage,
              if (car.nextServiceKm != null) 'nextServiceKm': car.nextServiceKm,
              if (car.nextServiceDate != null)
                'nextServiceDate': Timestamp.fromDate(car.nextServiceDate!),
              if (isNew) 'createdAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true));
        await batch.commit();
        await ref.collection('mileageHistory').add(
            {'value': car.mileage, 'at': FieldValue.serverTimestamp()});
      });

  @override
  Future<Result<Car>> updateMileage(String carId, int mileage) =>
      _guard(() async {
        final ref = db.collection('cars').doc(carId);
        await ref.update({'mileage': mileage});
        await ref.collection('mileageHistory').add({
          'value': mileage,
          'at': FieldValue.serverTimestamp(),
        });
        final doc = await ref.get();
        return _fromDoc(doc);
      });

  @override
  Future<Result<void>> delete(String id) =>
      _guard(() => db.collection('cars').doc(id).delete());
}
