import '../../../core/base/pagination.dart';
import '../../../core/base/result.dart';
import 'car.dart';

abstract class CarRepository {
  Future<Result<PageData<Car>>> getPage(String ownerId, Object? cursor);
  Future<Result<Map<String, List<String>>>> getBrands();
  Future<Result<void>> save(Car car);
  Future<Result<Car>> updateMileage(String carId, int mileage);
  Future<Result<void>> delete(String id);
}
