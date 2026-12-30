import '../../../core/base/pagination.dart';
import '../../../core/base/result.dart';
import 'car.dart';
import 'car_repository.dart';

class GetCarsPageUseCase
    implements UseCase<PageData<Car>, ({String ownerId, Object? cursor})> {
  GetCarsPageUseCase(this.repository);
  final CarRepository repository;

  @override
  Future<Result<PageData<Car>>> call(({String ownerId, Object? cursor}) p) =>
      repository.getPage(p.ownerId, p.cursor);
}

class GetBrandsUseCase
    implements UseCase<Map<String, List<String>>, NoParams> {
  GetBrandsUseCase(this.repository);
  final CarRepository repository;

  @override
  Future<Result<Map<String, List<String>>>> call(NoParams p) =>
      repository.getBrands();
}

class SaveCarUseCase implements UseCase<void, ({Car car, int oldMileage})> {
  SaveCarUseCase(this.repository);
  final CarRepository repository;

  static final _plate = RegExp(r'^\d{2} KG \d{3} [A-Z]{3}$');
  static final _vin = RegExp(r'^[A-HJ-NPR-Z0-9]{17}$');

  @override
  Future<Result<void>> call(({Car car, int oldMileage}) p) async {
    final car = p.car;
    if (car.brand.isEmpty || car.model.isEmpty) {
      return const Err(Failure('Выберите марку и модель'));
    }
    if (!_plate.hasMatch(car.plate)) {
      return const Err(Failure('Госномер: 01 KG 123 ABC'));
    }
    if (!_vin.hasMatch(car.vin)) {
      return const Err(Failure('VIN: 17 латинских букв и цифр'));
    }
    if (car.mileage < 0 || car.mileage < p.oldMileage) {
      return const Err(Failure('Пробег не может уменьшиться'));
    }
    return repository.save(car);
  }
}

class UpdateMileageUseCase
    implements UseCase<Car, ({Car car, int newMileage})> {
  UpdateMileageUseCase(this.repository);
  final CarRepository repository;

  @override
  Future<Result<Car>> call(({Car car, int newMileage}) p) async {
    if (p.newMileage < 0 || p.newMileage < p.car.mileage) {
      return const Err(Failure('Пробег не может уменьшиться'));
    }
    if (p.newMileage == p.car.mileage) {
      return Ok(p.car);
    }
    return repository.updateMileage(p.car.id, p.newMileage);
  }
}

class DeleteCarUseCase implements UseCase<void, String> {
  DeleteCarUseCase(this.repository);
  final CarRepository repository;

  @override
  Future<Result<void>> call(String id) => repository.delete(id);
}

class NextServiceInfo {
  const NextServiceInfo({
    required this.kmLeft,
    required this.daysLeft,
    required this.targetKm,
    required this.targetDate,
  });

  final int kmLeft;
  final int daysLeft;
  final int targetKm;
  final DateTime targetDate;

  bool get isDueSoon => kmLeft <= 1000 || daysLeft <= 30;
  bool get isOverdue => kmLeft <= 0 || daysLeft <= 0;
}

class CalculateNextServiceUseCase {
  const CalculateNextServiceUseCase();

  NextServiceInfo? call({
    required int currentMileage,
    required int? nextServiceKm,
    required DateTime? nextServiceDate,
    DateTime? now,
  }) {
    if (nextServiceKm == null && nextServiceDate == null) return null;
    final today = now ?? DateTime.now();
    final targetKm = nextServiceKm ?? (currentMileage + 10000);
    final targetDate = nextServiceDate ?? today.add(const Duration(days: 365));
    return NextServiceInfo(
      kmLeft: targetKm - currentMileage,
      daysLeft: targetDate.difference(today).inDays,
      targetKm: targetKm,
      targetDate: targetDate,
    );
  }
}
