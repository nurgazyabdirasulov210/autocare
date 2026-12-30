import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

extension ContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  void showSnack(String text) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

extension StringX on String {
  bool get isValidPhone => RegExp(r'^\+996\d{9}$').hasMatch(this);
  bool get isValidPlate => RegExp(r'^\d{2} KG \d{3} [A-Z]{3}$').hasMatch(this);
  bool get isValidVin => RegExp(r'^[A-HJ-NPR-Z0-9]{17}$').hasMatch(this);
}

extension NumMoneyX on num {
  String get money {
    final abs = round().abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < abs.length; i++) {
      if (i > 0 && (abs.length - i) % 3 == 0) buf.write(' ');
      buf.write(abs[i]);
    }
    return '${this < 0 ? '-' : ''}$buf сом';
  }
}

extension DateTimeX on DateTime {
  String _two(int n) => n.toString().padLeft(2, '0');
  String get formattedDay => '${_two(day)}.${_two(month)}.$year';
  String get formattedShort => '${_two(day)}.${_two(month)}';
  String get formattedTime => '${_two(hour)}:${_two(minute)}';
  String get formatted => '$formattedDay $formattedTime';

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  String get weekdayShort => switch (weekday) {
        DateTime.monday => 'Пн',
        DateTime.tuesday => 'Вт',
        DateTime.wednesday => 'Ср',
        DateTime.thursday => 'Чт',
        DateTime.friday => 'Пт',
        DateTime.saturday => 'Сб',
        DateTime.sunday => 'Вс',
        _ => '',
      };

  String get weekdayFull => switch (weekday) {
        DateTime.monday => 'Понедельник',
        DateTime.tuesday => 'Вторник',
        DateTime.wednesday => 'Среда',
        DateTime.thursday => 'Четверг',
        DateTime.friday => 'Пятница',
        DateTime.saturday => 'Суббота',
        DateTime.sunday => 'Воскресенье',
        _ => '',
      };
}

/// Auto-formats Kyrgyz license plates as `01 KG 123 ABC`.
class PlateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    // Strip optional manually typed "KG" right after 2 digits so users can type naturally
    var digits1 = '';
    var digits2 = '';
    var letters = '';
    var i = 0;

    while (i < raw.length && digits1.length < 2) {
      final ch = raw[i];
      if (RegExp(r'\d').hasMatch(ch)) {
        digits1 += ch;
      }
      i++;
    }
    if (raw.substring(i).startsWith('KG')) {
      i += 2;
    }
    while (i < raw.length && digits2.length < 3) {
      final ch = raw[i];
      if (RegExp(r'\d').hasMatch(ch)) {
        digits2 += ch;
      } else {
        break;
      }
      i++;
    }
    while (i < raw.length && letters.length < 3) {
      final ch = raw[i];
      if (RegExp(r'[A-Z]').hasMatch(ch)) {
        letters += ch;
      }
      i++;
    }

    final buf = StringBuffer(digits1);
    if (digits1.length == 2 && (digits2.isNotEmpty || letters.isNotEmpty)) {
      buf.write(' KG ');
      buf.write(digits2);
    }
    if (digits2.length == 3 && letters.isNotEmpty) {
      buf.write(' ');
      buf.write(letters);
    }
    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
