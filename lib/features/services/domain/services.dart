import 'package:equatable/equatable.dart';

import '../../../core/base/result.dart';
import '../../../core/enums/service_category.dart';

class Service extends Equatable {
  const Service(
    this.title,
    this.category,
    this.priceFrom,
    this.durationMin, {
    this.description = '',
    this.masterIds = const [],
    this.remindKm,
    this.remindMonths,
  });

  final String title;
  final ServiceCategory category;
  final int priceFrom;
  final int durationMin;
  final String description;
  final List<String> masterIds;
  final int? remindKm;
  final int? remindMonths;

  @override
  List<Object?> get props => [
        title,
        category,
        priceFrom,
        durationMin,
        description,
        masterIds,
        remindKm,
        remindMonths,
      ];
}

abstract class ServiceRepository {
  Future<Result<List<Service>>> getAll();
  Future<void> save(Service service, String? oldTitle);
  Future<void> delete(String title);
}

class GetServicesUseCase implements UseCase<List<Service>, String> {
  GetServicesUseCase(this.repository);
  final ServiceRepository repository;

  @override
  Future<Result<List<Service>>> call(String query) async {
    final text = query.trim().toLowerCase();
    return switch (await repository.getAll()) {
      Ok(:final data) => Ok(data
          .where((s) =>
              s.title.toLowerCase().contains(text) ||
              s.category.title.toLowerCase().contains(text))
          .toList()),
      Err(:final failure) => Err(failure),
    };
  }
}
