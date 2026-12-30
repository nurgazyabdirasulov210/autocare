import 'package:equatable/equatable.dart';

import '../../../core/enums/car_enums.dart';

class MileageEntry extends Equatable {
  const MileageEntry({required this.value, required this.at});

  final int value;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'value': value,
        'at': at.toIso8601String(),
      };

  factory MileageEntry.fromJson(Map<String, dynamic> j) => MileageEntry(
        value: j['value'] as int? ?? 0,
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
      );

  @override
  List<Object?> get props => [value, at];
}

class Car extends Equatable {
  const Car({
    required this.id,
    required this.ownerId,
    required this.brand,
    required this.model,
    required this.year,
    required this.plate,
    required this.vin,
    required this.fuel,
    required this.gearbox,
    required this.mileage,
    this.photoBase64,
    this.nextServiceKm,
    this.nextServiceDate,
    this.mileageHistory = const [],
  });

  final String id;
  final String ownerId;
  final String brand;
  final String model;
  final int year;
  final String plate;
  final String vin;
  final FuelType fuel;
  final Gearbox gearbox;
  final int mileage;
  final String? photoBase64;
  final int? nextServiceKm;
  final DateTime? nextServiceDate;
  final List<MileageEntry> mileageHistory;

  String get fullName => '$brand $model';
  String get displayLabel => '$brand $model · $plate';

  Car copyWith({
    String? id,
    String? ownerId,
    String? brand,
    String? model,
    int? year,
    String? plate,
    String? vin,
    FuelType? fuel,
    Gearbox? gearbox,
    int? mileage,
    String? photoBase64,
    bool clearPhoto = false,
    int? nextServiceKm,
    DateTime? nextServiceDate,
    List<MileageEntry>? mileageHistory,
  }) =>
      Car(
        id: id ?? this.id,
        ownerId: ownerId ?? this.ownerId,
        brand: brand ?? this.brand,
        model: model ?? this.model,
        year: year ?? this.year,
        plate: plate ?? this.plate,
        vin: vin ?? this.vin,
        fuel: fuel ?? this.fuel,
        gearbox: gearbox ?? this.gearbox,
        mileage: mileage ?? this.mileage,
        photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
        nextServiceKm: nextServiceKm ?? this.nextServiceKm,
        nextServiceDate: nextServiceDate ?? this.nextServiceDate,
        mileageHistory: mileageHistory ?? this.mileageHistory,
      );

  @override
  List<Object?> get props => [
        id,
        ownerId,
        brand,
        model,
        year,
        plate,
        vin,
        fuel,
        gearbox,
        mileage,
        photoBase64,
        nextServiceKm,
        nextServiceDate,
        mileageHistory,
      ];
}
