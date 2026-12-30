import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection.dart';
import '../../../core/app_strings.dart';
import '../../../core/base/pagination.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/widgets.dart';
import '../domain/car.dart';
import '../domain/car_use_cases.dart';
import 'car_form_screen.dart';
import 'car_screen.dart';
import 'cars_cubit.dart';

class GarageScreen extends StatelessWidget {
  const GarageScreen({super.key, required this.ownerId, this.onCarsChanged});
  final String ownerId;
  final VoidCallback? onCarsChanged;

  Future<void> _openForm(BuildContext context, Car? car) async {
    final cubit = context.read<CarsCubit>();
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CarFormScreen(ownerId: ownerId, car: car),
      ),
    );
    if (saved == true) {
      await cubit.refresh();
      onCarsChanged?.call();
    }
  }

  Future<void> _confirmDelete(BuildContext context, Car car) async {
    final cubit = context.read<CarsCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text(AppStrings.confirmDeleteCar),
        content: Text(car.displayLabel),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await cubit.remove(car.id);
      onCarsChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nextCalc = getIt<CalculateNextServiceUseCase>();
    return BlocProvider(
      create: (_) => getIt<CarsCubit>(param1: ownerId)..loadMore(),
      child: BlocBuilder<CarsCubit, PaginatedState<Car>>(
        builder: (context, state) {
          final cubit = context.read<CarsCubit>();
          return Scaffold(
            appBar: const BigBar('Мой', 'гараж'),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _openForm(context, null),
              icon: const Icon(Icons.add),
              label: const Text(AppStrings.addCar),
            ),
            body: Sheet(
              child: RefreshIndicator(
                onRefresh: cubit.refresh,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 200 && state.error == null) {
                      cubit.loadMore();
                    }
                    return false;
                  },
                  child: state.items.isEmpty && !state.loading && state.error == null
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 60),
                            EmptyStateView(
                              icon: Icons.directions_car_outlined,
                              title: AppStrings.empty,
                              subtitle: AppStrings.addFirstCarHint,
                              actionLabel: AppStrings.addCar,
                              onAction: () => _openForm(context, null),
                            ),
                          ],
                        )
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 96),
                          children: [
                            for (final car in state.items) ...[
                              () {
                                final next = nextCalc(
                                  currentMileage: car.mileage,
                                  nextServiceKm: car.nextServiceKm,
                                  nextServiceDate: car.nextServiceDate,
                                );
                                return Card(
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => CarScreen(car: car),
                                        ),
                                      );
                                      await cubit.refresh();
                                      onCarsChanged?.call();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: CarTitle(
                                                  car.fullName,
                                                  car.year,
                                                ),
                                              ),
                                              Hero(
                                                tag: 'car_${car.id}',
                                                child: LocalOrAssetImage(
                                                  base64Data: car.photoBase64,
                                                  width: 112,
                                                  height: 64,
                                                  fit: car.photoBase64 == null
                                                      ? BoxFit.contain
                                                      : BoxFit.cover,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (next != null) ...[
                                            const SizedBox(height: 10),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: (next.isOverdue
                                                        ? Colors.red
                                                        : next.isDueSoon
                                                            ? Colors.orange
                                                            : Colors.teal)
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                next.isOverdue
                                                    ? '${AppStrings.nextService}: пора сейчас!'
                                                    : '${AppStrings.nextService}: ${next.kmLeft} км или ${next.daysLeft} дн.',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: next.isOverdue
                                                      ? Colors.red
                                                      : next.isDueSoon
                                                          ? Colors.orange.shade800
                                                          : Colors.teal,
                                                ),
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 14),
                                          Row(
                                            children: [
                                              Spec(AppStrings.plate, car.plate),
                                              Spec(
                                                AppStrings.mileage,
                                                '${car.mileage} ${AppStrings.km}',
                                              ),
                                              IconButton.filledTonal(
                                                onPressed: () =>
                                                    _openForm(context, car),
                                                icon: const Icon(
                                                    Icons.edit_outlined,
                                                    size: 20),
                                              ),
                                              const SizedBox(width: 6),
                                              IconButton.filledTonal(
                                                onPressed: () =>
                                                    _confirmDelete(context, car),
                                                icon: Icon(
                                                  Icons.delete_outline,
                                                  size: 20,
                                                  color: context.colors.error,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }(),
                            ],
                            if (state.loading)
                              const Padding(
                                padding: EdgeInsets.all(20),
                                child:
                                    Center(child: CircularProgressIndicator()),
                              )
                            else if (state.error != null) ...[
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  state.error!,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              TextButton(
                                onPressed: cubit.loadMore,
                                child: const Text(AppStrings.retry),
                              ),
                            ] else if (!state.hasMore)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  AppStrings.noMore,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
