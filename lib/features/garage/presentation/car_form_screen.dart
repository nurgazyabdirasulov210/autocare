import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/di/injection.dart';
import '../../../core/app_strings.dart';
import '../../../core/base/result.dart';
import '../../../core/enums/car_enums.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/services/photo_service.dart';
import '../../../core/widgets.dart';
import '../domain/car.dart';
import '../domain/car_use_cases.dart';

class CarFormScreen extends StatefulWidget {
  const CarFormScreen({super.key, required this.ownerId, this.car});
  final String ownerId;
  final Car? car;

  @override
  State<CarFormScreen> createState() => _CarFormScreenState();
}

class _CarFormScreenState extends State<CarFormScreen> {
  late final _plate = TextEditingController(text: widget.car?.plate);
  late final _vin = TextEditingController(text: widget.car?.vin);
  late final _mileage =
      TextEditingController(text: widget.car?.mileage.toString());
  late String? _brand = widget.car?.brand;
  late String? _model = widget.car?.model;
  late int _year = widget.car?.year ?? DateTime.now().year;
  late FuelType _fuel = widget.car?.fuel ?? FuelType.petrol;
  late Gearbox _gearbox = widget.car?.gearbox ?? Gearbox.automatic;
  late String? _photoBase64 = widget.car?.photoBase64;
  late final _brands = getIt<GetBrandsUseCase>()(const NoParams());
  bool _saving = false;

  @override
  void dispose() {
    _plate.dispose();
    _vin.dispose();
    _mileage.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final data = await getIt<PhotoService>().pickBase64(maxWidth: 800);
    if (data != null && mounted) {
      setState(() => _photoBase64 = data);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final baseCar = widget.car;
    final car = Car(
      id: baseCar?.id ?? '',
      ownerId: widget.ownerId,
      brand: _brand ?? '',
      model: _model ?? '',
      year: _year,
      plate: _plate.text.trim().toUpperCase(),
      vin: _vin.text.trim().toUpperCase(),
      fuel: _fuel,
      gearbox: _gearbox,
      mileage: int.tryParse(_mileage.text.trim()) ?? -1,
      photoBase64: _photoBase64,
      nextServiceKm: baseCar?.nextServiceKm,
      nextServiceDate: baseCar?.nextServiceDate,
      mileageHistory: baseCar?.mileageHistory ?? const [],
    );
    final result = await getIt<SaveCarUseCase>()(
      (car: car, oldMileage: baseCar?.mileage ?? 0),
    );
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        context.showSnack(failure.message);
        setState(() => _saving = false);
    }
  }

  Widget _drop<T>(
    String label,
    T? value,
    List<T> items,
    String Function(T) title,
    void Function(T?) onChanged, {
    Key? key,
  }) {
    return DropdownButtonFormField<T>(
      key: key,
      initialValue: items.contains(value) ? value : null,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final i in items)
          DropdownMenuItem(value: i, child: Text(title(i))),
      ],
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.car != null;
    return Scaffold(
      appBar: BigBar(isEdit ? 'Изменить' : 'Добавить', 'автомобиль'),
      body: Sheet(
        child: FutureBuilder(
          future: _brands,
          builder: (context, snapshot) {
            final result = snapshot.data;
            if (result == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final map = switch (result) {
              Ok(:final data) => data,
              Err() => <String, List<String>>{},
            };
            final now = DateTime.now().year;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: context.colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        LocalOrAssetImage(
                          base64Data: _photoBase64,
                          fit: _photoBase64 == null
                              ? BoxFit.contain
                              : BoxFit.cover,
                        ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: FilledButton.tonalIcon(
                            onPressed: _pickPhoto,
                            icon: const Icon(Icons.photo_camera_outlined,
                                size: 18),
                            label: const Text(AppStrings.addPhoto),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _drop<String>(
                  AppStrings.brand,
                  _brand,
                  map.keys.toList(),
                  (v) => v,
                  (v) => setState(() {
                    _brand = v;
                    _model = null;
                  }),
                ),
                const SizedBox(height: 12),
                _drop<String>(
                  AppStrings.model,
                  _model,
                  map[_brand] ?? [],
                  (v) => v,
                  (v) => setState(() => _model = v),
                  key: ValueKey(_brand),
                ),
                const SizedBox(height: 12),
                _drop<int>(
                  AppStrings.year,
                  _year,
                  [for (var y = now; y >= 1970; y--) y],
                  (v) => '$v',
                  (v) => setState(() => _year = v!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _plate,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [PlateInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: AppStrings.plate,
                    hintText: AppStrings.plateHint,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _vin,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(17),
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: AppStrings.vin,
                    hintText: 'JTNB11HK103456789',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _drop<FuelType>(
                        AppStrings.fuel,
                        _fuel,
                        FuelType.values,
                        (v) => v.title,
                        (v) => setState(() => _fuel = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _drop<Gearbox>(
                        AppStrings.gearbox,
                        _gearbox,
                        Gearbox.values,
                        (v) => v.title,
                        (v) => setState(() => _gearbox = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _mileage,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: '${AppStrings.mileage}, ${AppStrings.km}',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? AppStrings.loading : AppStrings.save),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
