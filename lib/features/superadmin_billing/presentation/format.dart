import 'package:intl/intl.dart';

import '../../../core/network/paginated.dart';

final _money = NumberFormat.currency(locale: 'en_IN', symbol: '', decimalDigits: 2);
final _date = DateFormat('d MMM y');
final _dateTime = DateFormat('d MMM y, h:mm a');
final _month = DateFormat('MMM yy');

/// Display only. Amounts travel as strings; this never feeds a request.
String formatMoney(String amount, [String symbol = '₹']) =>
    '$symbol${_money.format(toNum(amount))}';

/// Compact (₹1.2K / ₹3.4L) for chart labels and tiles.
String formatCompact(String amount, [String symbol = '₹']) {
  final v = toNum(amount);
  final a = v.abs();
  String body;
  if (a >= 10000000) {
    body = '${(a / 10000000).toStringAsFixed(1)}Cr';
  } else if (a >= 100000) {
    body = '${(a / 100000).toStringAsFixed(1)}L';
  } else if (a >= 1000) {
    body = '${(a / 1000).toStringAsFixed(1)}K';
  } else {
    body = a.toStringAsFixed(0);
  }
  return '${v < 0 ? '-' : ''}$symbol$body';
}

/// Platform time zone is Asia/Kolkata (UTC+5:30), per the API reference.
DateTime toPlatformTime(DateTime utc) =>
    utc.toUtc().add(const Duration(hours: 5, minutes: 30));

String formatDate(DateTime? d) =>
    d == null ? '—' : _date.format(toPlatformTime(d));
String formatDateTime(DateTime? d) =>
    d == null ? '—' : _dateTime.format(toPlatformTime(d));
String formatDateOnly(String? isoDate) {
  final d = isoDate == null ? null : DateTime.tryParse(isoDate);
  return d == null ? '—' : _date.format(d);
}

String formatMonth(String yyyyMm) {
  final d = DateTime.tryParse('$yyyyMm-01');
  return d == null ? yyyyMm : _month.format(d);
}

String apiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String percent(double? v) => v == null ? '—' : '${v.toStringAsFixed(1)}%';

String titleCase(String s) => s.isEmpty
    ? s
    : s
          .replaceAll('_', ' ')
          .split(' ')
          .map(
            (w) => w.isEmpty
                ? w
                : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
          )
          .join(' ');
