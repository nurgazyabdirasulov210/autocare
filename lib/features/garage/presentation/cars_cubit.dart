import '../../../core/base/pagination.dart';
import '../../../core/base/result.dart';
import '../domain/car.dart';
import '../domain/car_use_cases.dart';

class CarsCubit extends BasePaginationCubit<Car> {
  CarsCubit(this.ownerId, this._getPage, this._delete);

  final String ownerId;
  final GetCarsPageUseCase _getPage;
  final DeleteCarUseCase _delete;

  @override
  Future<Result<PageData<Car>>> fetchPage(Object? cursor) =>
      _getPage((ownerId: ownerId, cursor: cursor));

  Future<void> remove(String id) async {
    await _delete(id);
    await refresh();
  }
}
