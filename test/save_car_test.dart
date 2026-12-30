import 'package:autocare/core/base/pagination.dart';
import 'package:autocare/core/base/result.dart';
import 'package:autocare/core/enums/car_enums.dart';
import 'package:autocare/core/extensions/extensions.dart';
import 'package:autocare/features/garage/domain/car.dart';
import 'package:autocare/features/garage/domain/car_repository.dart';
import 'package:autocare/features/garage/domain/car_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCarRepository implements CarRepository {
  @override
  Future<Result<void>> save(Car car) async => const Ok(null);

  @override
  Future<Result<Car>> updateMileage(String carId, int mileage) async => Ok(
        Car(
          id: carId,
          ownerId: 'u',
          brand: 'Toyota',
          model: 'Camry',
          year: 2020,
          plate: '01 KG 123 ABC',
          vin: 'JTNB11HK103456789',
          fuel: FuelType.petrol,
          gearbox: Gearbox.automatic,
          mileage: mileage,
        ),
      );

  @override
  Future<Result<void>> delete(String id) async => const Ok(null);

  @override
  Future<Result<PageData<Car>>> getPage(String o, Object? c) async =>
      const Ok(PageData([], null, false));

  @override
  Future<Result<Map<String, List<String>>>> getBrands() async => const Ok({});
}

void main() {
  const car = Car(
    id: 'c1',
    ownerId: 'u',
    brand: 'Toyota',
    model: 'Camry',
    year: 2020,
    plate: '01 KG 123 ABC',
    vin: 'JTNB11HK103456789',
    fuel: FuelType.petrol,
    gearbox: Gearbox.automatic,
    mileage: 1000,
  );
  final repo = FakeCarRepository();
  final saveCar = SaveCarUseCase(repo);
  final updateMileage = UpdateMileageUseCase(repo);

  test('правильная машина сохраняется', () async {
    expect(await saveCar((car: car, oldMileage: 0)), isA<Ok<void>>());
  });

  test('неверный госномер отклоняется', () async {
    final bad = car.copyWith(plate: '12345');
    expect(await saveCar((car: bad, oldMileage: 0)), isA<Err<void>>());
  });

  test('неверный VIN отклоняется', () async {
    final bad = car.copyWith(vin: 'SHORT');
    expect(await saveCar((car: bad, oldMileage: 0)), isA<Err<void>>());
  });

  test('пробег не может уменьшиться при сохранении', () async {
    expect(await saveCar((car: car, oldMileage: 2000)), isA<Err<void>>());
  });

  test('UpdateMileageUseCase блокирует уменьшение и сохраняет рост', () async {
    expect(await updateMileage((car: car, newMileage: 900)), isA<Err<Car>>());
    final res = await updateMileage((car: car, newMileage: 1500));
    expect(res, isA<Ok<Car>>());
    expect((res as Ok<Car>).data.mileage, 1500);
  });

  test('CalculateNextServiceUseCase считает остаток км и дней', () {
    final now = DateTime(2030, 1, 1);
    final info = const CalculateNextServiceUseCase()(
      currentMileage: 64200,
      nextServiceKm: 65000,
      nextServiceDate: DateTime(2030, 1, 20),
      now: now,
    );
    expect(info?.kmLeft, 800);
    expect(info?.daysLeft, 19);
    expect(info?.isDueSoon, isTrue);
    expect(info?.isOverdue, isFalse);
  });

  test('extensions форматируют деньги, телефон и маску госномера', () {
    expect(12400.money, '12 400 сом');
    expect('+996700123456'.isValidPhone, isTrue);
    expect('0700123456'.isValidPhone, isFalse);
    final formatted = PlateInputFormatter().formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '01123abc'),
    );
    expect(formatted.text, '01 KG 123 ABC');
  });
}
