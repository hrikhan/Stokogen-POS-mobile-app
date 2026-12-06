import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/features/orders/domain/money.dart';

void main() {
  group('Money.parse', () {
    test('parses API decimals without floats', () {
      expect(Money.parse('350.00').cents, 35000);
      expect(Money.parse('0.5').cents, 50);
      expect(Money.parse('12').cents, 1200);
      expect(Money.parse('0.10').cents, 10);
      expect(Money.parse('-5.25').cents, -525);
    });

    test('invalid or null becomes zero', () {
      expect(Money.parse(null), Money.zero);
      expect(Money.parse(''), Money.zero);
      expect(Money.parse('abc'), Money.zero);
    });

    test('rounds half up on the third decimal', () {
      expect(Money.parse('1.005').cents, 101);
      expect(Money.parse('1.004').cents, 100);
    });

    test('0.1 + 0.2 is exactly 0.30 (no float drift)', () {
      expect((Money.parse('0.1') + Money.parse('0.2')).api, '0.30');
    });
  });

  group('Money.tryParseInput', () {
    test('accepts commas and spaces', () {
      expect(Money.tryParseInput(' 1,250.50 ')!.cents, 125050);
    });
    test('rejects junk and empty', () {
      expect(Money.tryParseInput(''), isNull);
      expect(Money.tryParseInput('.'), isNull);
      expect(Money.tryParseInput('12a'), isNull);
    });
  });

  group('formatting', () {
    test('api string always has 2 decimals', () {
      expect(const Money(5).api, '0.05');
      expect(const Money(100000).api, '1000.00');
      expect(const Money(-250).api, '-2.50');
    });

    test('format groups thousands and adds the symbol', () {
      expect(const Money(125050).format('BDT'), '৳1,250.50');
      expect(const Money(100000000).format('USD'), r'$1,000,000.00');
      expect(const Money(100).format(''), '1.00');
      expect(const Money(100).format('XYZ'), 'XYZ 1.00');
    });
  });

  group('percent', () {
    test('5% of 1100.00 is 55.00', () {
      expect(Money.parse('1100.00').percent('5.00').api, '55.00');
    });
    test('rounds half up', () {
      // 10.5% of 0.10 = 0.0105 -> 0.01
      expect(Money.parse('0.10').percent('10.50').api, '0.01');
      // 5% of 0.10 = 0.005 -> rounds up to 0.01
      expect(Money.parse('0.10').percent('5.00').api, '0.01');
    });
    test('zero percent is zero', () {
      expect(Money.parse('999.99').percent('0.00'), Money.zero);
    });
  });

  test('min / max / compare', () {
    const a = Money(100), b = Money(200);
    expect(a.min(b), a);
    expect(a.max(b), b);
    expect(a.compareTo(b), lessThan(0));
  });
}
