import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' hide Order;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/orders/data/order_models.dart';
import 'package:stokogen_mobile/features/orders/domain/money.dart';
import 'package:stokogen_mobile/features/orders/domain/order_entities.dart';
import 'package:stokogen_mobile/features/orders/domain/order_usecases.dart';
import 'package:stokogen_mobile/features/pos/domain/cart.dart';
import 'package:stokogen_mobile/features/pos/presentation/cart_cubit.dart';

class _MockCreate extends Mock implements CreateOrder {}

class _MockUpdate extends Mock implements UpdateOrder {}

class _FakeNewOrder extends Fake implements NewOrder {}

class _FakePatch extends Fake implements OrderPatch {}

Order _order() => OrderModels.order({
  'id': 'ord1',
  'order_number': 'ORD-1',
  'branch': {'id': 'br1', 'name': 'Main'},
  'order_type': 'DINE_IN',
  'subtotal': '10.00',
  'tax_amount': '0.00',
  'payable_amount': '10.00',
  'paid_amount': '0.00',
  'payment_status': 'UNPAID',
  'items': <dynamic>[],
  'payments': <dynamic>[],
  'tables': <dynamic>[],
});

CartLine _line(String key, {int qty = 1}) => CartLine(
  key: key,
  name: 'Burger',
  menuItemId: 'm1',
  variantId: 'v1',
  unitPrice: const Money(1000),
  quantity: qty,
);

void main() {
  late _MockCreate create;
  late _MockUpdate update;

  setUpAll(() {
    registerFallbackValue(_FakeNewOrder());
    registerFallbackValue(_FakePatch());
  });

  setUp(() {
    create = _MockCreate();
    update = _MockUpdate();
  });

  CartCubit build() =>
      CartCubit(createOrder: create, updateOrder: update)
        ..ensureContext(branchId: 'br1', userId: 'u1');

  test('identical lines merge quantities', () {
    final c = build()
      ..addLine(_line('a'))
      ..addLine(_line('a', qty: 2));
    expect(c.state.lines.single.quantity, 3);
  });

  test('quantity 0 removes the line', () {
    final c = build()
      ..addLine(_line('a'))
      ..setQuantity('a', 0);
    expect(c.state.lines, isEmpty);
  });

  test('ensureContext resets for another branch or user only', () {
    final c = build()..addLine(_line('a'));
    c.ensureContext(branchId: 'br1', userId: 'u1');
    expect(c.state.lines, hasLength(1));
    c.ensureContext(branchId: 'br2', userId: 'u1');
    expect(c.state.lines, isEmpty);
  });

  test('validate: empty cart, dine-in without table', () {
    final c = build();
    expect(c.validate(), isNotNull);
    c.addLine(_line('a'));
    expect(c.validate(), contains('table'));
    c.setOrderType(OrderType.takeaway);
    expect(c.validate(), isNull);
  });

  test('submit with invalid cart fails without calling the API', () async {
    final c = build();
    await c.submit();
    expect(c.state.submit, CartSubmit.failure);
    verifyNever(() => create(any()));
  });

  test('successful create clears the cart but keeps the result', () async {
    when(() => create(any())).thenAnswer((_) async => Right(_order()));
    final c = build()
      ..setOrderType(OrderType.takeaway)
      ..addLine(_line('a'));
    await c.submit();
    expect(c.state.submit, CartSubmit.success);
    expect(c.state.result?.id, 'ord1');
    expect(c.state.lines, isEmpty);
    final sent = verify(() => create(captureAny())).captured.single as NewOrder;
    expect(sent.type, OrderType.takeaway);
    expect(sent.items.single.quantity, 1);
    c.acknowledge();
    expect(c.state.result, isNull);
  });

  test('failed create keeps the cart and exposes the message', () async {
    when(
      () => create(any()),
    ).thenAnswer((_) async => const Left(NetworkFailure('offline')));
    final c = build()
      ..setOrderType(OrderType.takeaway)
      ..addLine(_line('a'));
    await c.submit();
    expect(c.state.submit, CartSubmit.failure);
    expect(c.state.lines, hasLength(1));
    expect(c.state.error, isNotNull);
  });

  test('edit mode patches the order instead of creating', () async {
    when(() => update(any(), any())).thenAnswer((_) async => Right(_order()));
    final c = CartCubit(createOrder: create, updateOrder: update)
      ..startEdit(_order(), userId: 'u1')
      ..setOrderType(OrderType.dineIn);
    expect(c.state.isEditing, isTrue);
    c.addLine(_line('a'));
    c.setTables(const [CartTable(id: 't1', number: 'T-1')]);
    await c.submit();
    verify(() => update('ord1', any())).called(1);
    verifyNever(() => create(any()));
    expect(c.state.submit, CartSubmit.success);
  });

  blocTest<CartCubit, CartState>(
    'clear keeps branch and user',
    build: build,
    act: (c) => c
      ..addLine(_line('a'))
      ..clear(),
    verify: (c) {
      expect(c.state.lines, isEmpty);
      expect(c.state.branchId, 'br1');
    },
  );
}
