enum FuelType {
  petrol('Бензин'),
  diesel('Дизель'),
  gas('Газ'),
  hybrid('Гибрид'),
  electric('Электро');

  const FuelType(this.title);
  final String title;

  static FuelType fromString(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => petrol);
}

enum Gearbox {
  manual('Механика'),
  automatic('Автомат'),
  cvt('Вариатор'),
  robot('Робот');

  const Gearbox(this.title);
  final String title;

  static Gearbox fromString(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => manual);
}
