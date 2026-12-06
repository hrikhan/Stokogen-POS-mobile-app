import 'package:equatable/equatable.dart';

/// Decimal-safe money in minor units (2 decimals). Never use `double` for
/// amounts that are sent to the API; amounts go out as strings via [api].
class Money extends Equatable implements Comparable<Money> {
  const Money(this.cents);

  static const zero = Money(0);

  final int cents;

  /// Parses API decimals ("350.00", "12", "0.5", null). Invalid -> zero.
  factory Money.parse(Object? v) {
    if (v == null) return zero;
    var s = '$v'.trim();
    if (s.isEmpty) return zero;
    final neg = s.startsWith('-');
    if (neg) s = s.substring(1);
    final parts = s.split('.');
    final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]);
    if (whole == null) return zero;
    var frac = parts.length > 1 ? parts[1] : '';
    if (!RegExp(r'^\d*$').hasMatch(frac)) return zero;
    // Round half up on the 3rd decimal.
    final round = frac.length > 2 && frac.codeUnitAt(2) >= 53 ? 1 : 0;
    frac = frac.padRight(2, '0').substring(0, 2);
    final c = whole * 100 + int.parse(frac) + round;
    return Money(neg ? -c : c);
  }

  /// User input: tolerant of commas and spaces. Null when not a number.
  static Money? tryParseInput(String input) {
    final s = input.trim().replaceAll(',', '');
    if (s.isEmpty ||
        !RegExp(r'^-?\d*\.?\d*$').hasMatch(s) ||
        s == '.' ||
        s == '-') {
      return null;
    }
    return Money.parse(s);
  }

  Money operator +(Money o) => Money(cents + o.cents);
  Money operator -(Money o) => Money(cents - o.cents);
  Money operator *(int q) => Money(cents * q);

  bool get isZero => cents == 0;
  bool get isNegative => cents < 0;
  bool get isPositive => cents > 0;

  /// `percent` is a decimal string such as "5.00" (basis points internally).
  /// Rounds half up (matches server rounding for non-negative amounts).
  Money percent(String percent) {
    final bp = Money.parse(percent).cents; // "5.00" -> 500 (percent * 100)
    return Money((cents * bp + 5000) ~/ 10000);
  }

  Money min(Money o) => cents <= o.cents ? this : o;
  Money max(Money o) => cents >= o.cents ? this : o;

  /// "350.00" — the exact string sent to the API.
  String get api {
    final neg = cents < 0;
    final a = cents.abs();
    return '${neg ? '-' : ''}${a ~/ 100}.${(a % 100).toString().padLeft(2, '0')}';
  }

  /// "৳1,250.00"
  String format([String currencyCode = '']) {
    final neg = cents < 0;
    final a = cents.abs();
    final whole = (a ~/ 100).toString();
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    final sym = currencySymbol(currencyCode);
    return '${neg ? '-' : ''}$sym$grouped.${(a % 100).toString().padLeft(2, '0')}';
  }

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  @override
  List<Object?> get props => [cents];
}

/// Symbol for an ISO code; falls back to "CODE " so nothing is ambiguous.
String currencySymbol(String code) {
  const map = {
    'BDT': '৳',
    'INR': '₹',
    'USD': r'$',
    'EUR': '€',
    'GBP': '£',
    'AED': 'AED ',
    'SAR': 'SAR ',
    'PKR': 'Rs ',
  };
  if (code.isEmpty) return '';
  return map[code.toUpperCase()] ?? '${code.toUpperCase()} ';
}
