import 'package:intl/intl.dart';

/// Human-friendly date and time formatting helpers used across features.
abstract final class DateFormatter {
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _monthDayFormat = DateFormat('MMM d');
  static final DateFormat _fullDateFormat = DateFormat('MMM d, y');
  static final DateFormat _weekdayFormat = DateFormat('EEEE');

  static String formatTime(DateTime dateTime) => _timeFormat.format(dateTime);

  static String formatRelativeDay(DateTime dateTime, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final target = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final diffDays = target.difference(today).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Tomorrow';
    if (diffDays == -1) return 'Yesterday';
    if (diffDays > 1 && diffDays < 7) return _weekdayFormat.format(dateTime);
    if (dateTime.year == reference.year) {
      return _monthDayFormat.format(dateTime);
    }
    return _fullDateFormat.format(dateTime);
  }

  static String formatTimestamp(DateTime dateTime, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(dateTime);

    if (diff.inSeconds < 45 && !diff.isNegative) return 'Just now';
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes}m ago';
    }

    final dayLabel = formatRelativeDay(dateTime, now: reference);
    if (dayLabel == 'Today') return formatTime(dateTime);
    return '$dayLabel · ${formatTime(dateTime)}';
  }

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
