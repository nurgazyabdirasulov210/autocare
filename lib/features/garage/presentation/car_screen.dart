import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/di/injection.dart';
import '../../../core/app_strings.dart';
import '../../../core/base/result.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/ref_layout.dart';
import '../../../core/services/photo_service.dart';
import '../../../core/widgets.dart';
import '../../jobs/jobs.dart';
import '../domain/car.dart';
import '../domain/car_use_cases.dart';
import 'car_form_screen.dart';

class CarScreen extends StatefulWidget {
  const CarScreen({super.key, required this.car});
  final Car car;

  @override
  State<CarScreen> createState() => _CarScreenState();
}

class _CarScreenState extends State<CarScreen> {
  late Car _car = widget.car;

  Future<void> _pickPhoto() async {
    final base64 = await getIt<PhotoService>().pickBase64(maxWidth: 900);
    if (base64 == null) return;
    final updated = _car.copyWith(photoBase64: base64);
    final result = await getIt<SaveCarUseCase>()(
      (car: updated, oldMileage: _car.mileage),
    );
    if (result is Ok<void> && mounted) {
      setState(() => _car = updated);
    }
  }

  Future<void> _updateMileage() async {
    final controller = TextEditingController(text: '${_car.mileage}');
    final value = await showDialog<int>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text(AppStrings.updateMileage),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: AppStrings.newMileage,
            helperText: 'Текущий: ${_car.mileage} ${AppStrings.km}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialog, int.tryParse(controller.text.trim())),
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    final result = await getIt<UpdateMileageUseCase>()(
      (car: _car, newMileage: value),
    );
    if (!mounted) return;
    switch (result) {
      case Ok(:final data):
        setState(() => _car = data);
        context.showSnack(AppStrings.mileageUpdated);
      case Err(:final failure):
        context.showSnack(failure.message);
    }
  }

  Future<void> _openEdit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CarFormScreen(ownerId: _car.ownerId, car: _car),
      ),
    );
    if (saved == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = getIt<JobRepository>()
        .getAll()
        .where((j) =>
            j.ownerId == _car.ownerId &&
            (j.carId == _car.id || j.car == _car.displayLabel))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final done = history.where((j) => j.status == JobStatus.completed).toList();
    final yearAgo = DateTime.now().subtract(const Duration(days: 365));
    final spent = done
        .where((j) => j.date.isAfter(yearAgo))
        .fold(0, (sum, j) => sum + j.total);

    final lastTo = done.where((j) => j.service.contains('ТО')).toList();
    final nextInfo = getIt<CalculateNextServiceUseCase>()(
      currentMileage: _car.mileage,
      nextServiceKm: _car.nextServiceKm ??
          (lastTo.isNotEmpty && lastTo.first.mileageAtService != null
              ? lastTo.first.mileageAtService! + 10000
              : null),
      nextServiceDate: _car.nextServiceDate ??
          (lastTo.isNotEmpty
              ? lastTo.first.date.add(const Duration(days: 365))
              : null),
    );

    final nextLabel = nextInfo == null
        ? AppStrings.noService
        : nextInfo.isOverdue
            ? 'Пора на ТО!'
            : 'через ${nextInfo.kmLeft} км\nили ${nextInfo.daysLeft} дн.';

    final sortedMileage = [..._car.mileageHistory]
      ..sort((a, b) => b.at.compareTo(a.at));

    return RefLayout(
      heroTag: 'car_${_car.id}',
      title: _car.fullName,
      year: '${_car.year}',
      image: GestureDetector(
        onTap: _car.photoBase64 != null
            ? () => showFullScreenPhoto(
                  context,
                  base64Data: _car.photoBase64!,
                  caption: _car.displayLabel,
                )
            : _pickPhoto,
        child: LocalOrAssetImage(
          base64Data: _car.photoBase64,
          width: 340,
          height: 185,
          fit: _car.photoBase64 == null ? BoxFit.contain : BoxFit.cover,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      specs: [
        ('пробег', '${_car.mileage}'),
        ('топливо', _car.fuel.title),
        ('коробка', _car.gearbox.title),
        ('номер', _car.plate),
      ],
      details: [
        ('следующее ТО', nextLabel),
        ('расходы за год', spent.money),
      ],
      actionIcon: Icons.edit_outlined,
      onAction: _openEdit,
      button: AppStrings.updateMileage,
      onButton: _updateMileage,
      extra: [
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                'VIN: ${_car.vin}',
                style: TextStyle(
                  color: context.colors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: const Text(AppStrings.addPhoto),
            ),
          ],
        ),
        const SectionHeader(AppStrings.history),
        if (history.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              AppStrings.noHistory,
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
          )
        else
          for (final job in history)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: ListTile(
                title: Text(
                  job.service,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${job.date.formattedDay} · ${job.master}'),
                    const SizedBox(height: 4),
                    StatusBadge(job.status, compact: true),
                  ],
                ),
                trailing: Text(
                  job.total > 0 ? job.total.money : '—',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
        if (sortedMileage.isNotEmpty) ...[
          const SectionHeader(AppStrings.mileageHistory),
          for (final entry in sortedMileage.take(6))
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Icon(Icons.speed_outlined,
                  size: 20, color: context.colors.onSurfaceVariant),
              title: Text(
                '${entry.value} ${AppStrings.km}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: Text(
                entry.at.formattedDay,
                style: TextStyle(color: context.colors.onSurfaceVariant),
              ),
            ),
        ],
      ],
    );
  }
}
