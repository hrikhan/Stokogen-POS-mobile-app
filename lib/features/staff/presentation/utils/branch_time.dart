import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Branch-local time helpers. API timestamps are UTC; display and entry
/// happen in the branch's IANA time zone (not the phone's).
class BranchTime {
  const BranchTime._();

  static bool _ready = false;

  static tz.Location _loc(String zone) {
    if (!_ready) {
      tzdata.initializeTimeZones();
      _ready = true;
    }
    try {
      return tz.getLocation(zone);
    } catch (_) {
      return tz.UTC;
    }
  }

  /// UTC instant -> branch wall clock (a plain DateTime with local fields).
  static DateTime toLocal(DateTime utc, String zone) {
    final t = tz.TZDateTime.from(utc, _loc(zone));
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  /// Branch wall clock fields -> UTC instant.
  static DateTime toUtc(DateTime wall, String zone) {
    final t = tz.TZDateTime(
      _loc(zone),
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
    );
    return t.toUtc();
  }

  /// Now as a branch wall clock.
  static DateTime nowLocal(String zone) =>
      toLocal(DateTime.now().toUtc(), zone);

  static String dateTime(DateTime utc, String zone) =>
      DateFormat('d MMM, h:mm a').format(toLocal(utc, zone));

  static String time(DateTime utc, String zone) =>
      DateFormat('h:mm a').format(toLocal(utc, zone));

  /// 485 -> "8h 05m".
  static String duration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  /// "09:00" -> "9:00 AM".
  static String hm12(String hm) {
    final p = hm.split(':');
    if (p.length < 2) return hm;
    final d = DateTime(
      2000,
      1,
      1,
      int.tryParse(p[0]) ?? 0,
      int.tryParse(p[1]) ?? 0,
    );
    return DateFormat('h:mm a').format(d);
  }
}
