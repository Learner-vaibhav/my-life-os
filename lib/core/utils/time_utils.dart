import 'package:intl/intl.dart';

class TimeUtils {
  TimeUtils._();

  static String dateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  static String formatMinutes(int totalMinutes, {bool use24Hour = true}) {
    final normalized = ((totalMinutes % 1440) + 1440) % 1440;
    final h = normalized ~/ 60;
    final m = normalized % 60;
    if (use24Hour) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '${hour12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  static String formatDuration(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static int computeOvernightSleepMinutes(int bedtimeMinutes, int wakeMinutes) {
    if (wakeMinutes >= bedtimeMinutes) {
      return wakeMinutes - bedtimeMinutes;
    }
    return (1440 - bedtimeMinutes) + wakeMinutes;
  }
}
