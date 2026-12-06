import 'package:dartz/dartz.dart' hide Order;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/customers/domain/customer_entities.dart';
import 'package:stokogen_mobile/features/customers/domain/customer_usecases.dart';
import 'package:stokogen_mobile/features/orders/data/order_models.dart';
import 'package:stokogen_mobile/features/orders/domain/order_entities.dart';
import 'package:stokogen_mobile/features/orders/domain/order_usecases.dart';
import 'package:stokogen_mobile/features/orders/presentation/payment_cubit.dart';

class _MockGet extends Mock implements GetOrder {}

class _MockSettings extends Mock implements GetLoyaltySettings {}

class _MockAdd extends Mock implements AddPayment {}

Order _order({bool customer = true, String paid = '0.00'}) =>
    OrderModels.order({
      'id': 'o1',
      'order_number': 'ORD-1',
      'branch': {'id': 'br1', 'name': 'Main'},
      'customer': customer
          ? {'id': 'c1', 'full_name': 'Nadia', 'loyalty_points': 50}
          : null,
      'order_type': 'TAKEAWAY',
      'subtotal': '100.00',
      'tax_amount': '0.00',
      'payable_amount': '100.00',
      'paid_amount': paid,
      'payment_status': 'UNPAID',
      'items': <dynamic>[],
      'payments': <dynamic>[],
      'tables': <dynamic>[],
    });

const _settings = LoyaltySettings(
  isEnabled: true,
  earnPoints: 1,
  earnPerAmount: '10.00',
  pointValue: '1.00',
  minRedeemPoints: 10,
  maxRedeemPercent: 50,
);

void main() {
  late _MockGet get;
  late _MockSettings settings;
  late _MockAdd add;

  setUpAll(
    () => registerFallbackValue(const PointsPaymentRequest('o', points: 1)),
  );

  setUp(() {
    get = _MockGet();
    settings = _MockSettings();
    add = _MockAdd();
  });

  PaymentCubit build() => PaymentCubit(
    orderId: 'o1',
    getOrder: get,
    getSettings: settings,
    addPayment: add,
  );

  Future<PaymentCubit> loaded({bool customer = true}) async {
    when(
      () => get('o1'),
    ).thenAnswer((_) async => Right(_order(customer: customer)));
    when(() => settings()).thenAnswer((_) async => const Right(_settings));
    final c = build();
    await c.load();
    return c;
  }

  group('computePointsRules', () {
    test('null without customer or when disabled', () {
      expect(
        computePointsRules(settings: _settings, order: _order(customer: false)),
        isNull,
      );
      expect(
        computePointsRules(
          settings: const LoyaltySettings(
            isEnabled: false,
            earnPoints: 1,
            earnPerAmount: '10.00',
            pointValue: '1.00',
            minRedeemPoints: 0,
            maxRedeemPercent: 50,
          ),
          order: _order(),
        ),
        isNull,
      );
    });

    test('capped by max-redeem percent and by the customer balance', () {
      final r = computePointsRules(settings: _settings, order: _order())!;
      expect(r.maxPoints, 50); // 50% of 100.00 at 1.00/pt, balance 50
      expect(r.minPoints, 10);
    });
  });

  test('load prefills the amount with the due amount', () async {
    final c = await loaded();
    expect(c.state.status, PaymentFormStatus.ready);
    expect(c.state.amountText, '100.00');
  });

  test('load failure surfaces an error state', () async {
    when(() => get('o1')).thenAnswer((_) async => Left(NetworkFailure()));
    final c = build();
    await c.load();
    expect(c.state.status, PaymentFormStatus.error);
  });

  group('validate', () {
    test('rejects zero and over-due amounts', () async {
      final c = await loaded(customer: false);
      c.setAmount('0');
      expect(c.validate(), isNotNull);
      c.setAmount('100.01');
      expect(c.validate(), contains('more than'));
      c.setAmount('100.00');
      expect(c.validate(), isNull);
    });

    test('points below minimum or above maximum are rejected', () async {
      final c = await loaded();
      c.setPoints('5');
      expect(c.validate(), contains('Minimum'));
      c.setPoints('51');
      expect(c.validate(), contains('at most'));
      c.setPoints('20');
      expect(c.validate(), isNull);
    });

    test('points cannot be used without a customer', () async {
      final c = await loaded(customer: false);
      c.setPoints('20');
      expect(c.validate(), contains('cannot be used'));
    });
  });

  group('submit picks the right request', () {
    setUp(() {
      when(() => add(any())).thenAnswer((_) async => const Right(unit));
    });

    test('money only', () async {
      final c = await loaded();
      c.setMethod(PaymentMethod.card);
      await c.submit();
      final r = verify(() => add(captureAny())).captured.single;
      expect(r, isA<MoneyPaymentRequest>());
      expect(c.state.status, PaymentFormStatus.done);
    });

    test('points + money is a split payment', () async {
      final c = await loaded();
      c.setPoints('20');
      expect(c.state.amountText, '80.00');
      await c.submit();
      final r = verify(() => add(captureAny())).captured.single;
      expect(r, isA<SplitPaymentRequest>());
      expect((r as SplitPaymentRequest).points, 20);
    });

    test('server error keeps the form open with the message', () async {
      when(
        () => add(any()),
      ).thenAnswer((_) async => Left(NetworkFailure('Server said no')));
      final c = await loaded();
      await c.submit();
      expect(c.state.status, PaymentFormStatus.ready);
      expect(c.state.error, isNotNull);
    });
  });
}
