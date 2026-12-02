import 'package:intl/intl.dart';

/// Locale-aware formatting of numbers, sizes and durations (arc42 §8.3).
abstract final class Formatters {
  /// `1234567` → `1,234,567` (en) / `1.234.567` (de).
  static String count(int value, String locale) => NumberFormat.decimalPattern(locale).format(value);

  /// Binary units with one decimal: `1536` → `1.5 KB` (en) / `1,5 KB` (de).
  static String bytes(int value, String locale) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var size = value.toDouble();
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    final number = unit == 0 ? count(value, locale) : NumberFormat('#,##0.#', locale).format(size);
    return '$number ${units[unit]}';
  }

  /// `41 s` → `00:41`, `3723 s` → `1:02:03`.
  static String elapsed(Duration duration) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
  }

  /// Date and time for the active locale.
  static String dateTime(DateTime value, String locale) => DateFormat.yMd(locale).add_Hm().format(value.toLocal());
}
