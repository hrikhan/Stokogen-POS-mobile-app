/// Display helpers for API decimal strings. Money stays a String end-to-end;
/// only formatting parses it.
class Money {
  const Money._();

  /// `"12345.5"` + `"৳"` -> `৳12,345.50`.
  static String format(String? amount, String symbol, {bool compact = false}) {
    final n = double.tryParse(amount ?? '') ?? 0;
    final neg = n < 0;
    final abs = n.abs();
    String body;
    if (compact && abs >= 1000000) {
      body = '${(abs / 1000000).toStringAsFixed(1)}M';
    } else if (compact && abs >= 1000) {
      body = '${(abs / 1000).toStringAsFixed(1)}K';
    } else {
      final fixed = abs.toStringAsFixed(2);
      final parts = fixed.split('.');
      final intPart = parts[0].replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ',',
      );
      body = '$intPart.${parts[1]}';
    }
    return '${neg ? '-' : ''}$symbol$body';
  }

  static double value(String? s) => double.tryParse(s ?? '') ?? 0;

  /// `DINE_IN` -> `Dine in`.
  static String label(String enumValue) {
    if (enumValue.isEmpty) return '';
    final t = enumValue.replaceAll('_', ' ').toLowerCase();
    return t[0].toUpperCase() + t.substring(1);
  }
}
