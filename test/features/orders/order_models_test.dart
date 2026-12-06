import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/features/orders/data/order_models.dart';
import 'package:stokogen_mobile/features/orders/domain/money.dart';
import 'package:stokogen_mobile/features/orders/domain/order_entities.dart';

/// Shaped like a real `GET /api/orders/` item (see API reference + live data).
Map<String, dynamic> orderJson() => {
  'id': 'ord1',
  'order_number': 'ORD-20261205-0001',
  'share_url': 'https://x/r/abc',
  'branch': {'id': 'br1', 'name': 'Main Branch'},
  'customer': {
    'id': 'cu1',
    'full_name': 'Nadia Islam',
    'phone': '0155',
    'loyalty_points': 50,
  },
  'tables': [
    {'id': 't1', 'table_number': 'T-1', 'capacity': 5, 'status': 'OCCUPIED'},
    {'id': 't2', 'table_number': 'T-2', 'capacity': 4, 'status': 'AVAILABLE'},
  ],
  'waiter': null,
  'offer': {'code': 'BURGER10', 'title': 'Burger Week'},
  'guest_count': 2,
  'order_type': 'DINE_IN',
  'subtotal': '85.00',
  'discount_amount': '5.00',
  'tax_amount': '4.00',
  'service_charge': '0.00',
  'delivery_charge': '0.00',
  'paid_amount': '30.00',
  'payable_amount': '84.00',
  'payment_status': 'PARTIAL',
  'notes': '',
  'items': [
    {
      'id': 'l1',
      'menu_item': 'm1',
      'variant': 'v1',
      'combo': null,
      'item_name': 'Crispy Chicken Burger - Large',
      'quantity': 5,
      'unit_price': '15.00',
      'total_price': '85.00',
      'kitchen_status': 'SERVED',
      'note': null,
      'addons': [
        {'id': 'x1', 'addon': 'a1', 'name': 'Extra Cheese', 'price': '1.00'},
        {'id': 'x2', 'addon': 'a1', 'name': 'Extra Cheese', 'price': '1.00'},
      ],
      'modifiers': [
        {
          'id': 'y1',
          'modifier_option': 'o1',
          'group_name': 'Spice',
          'name': 'Hot',
          'extra_price': '0.00',
        },
      ],
    },
  ],
  'payments': [
    {
      'id': 'p1',
      'amount': '30.00',
      'payment_method': 'CASH',
      'loyalty_points': 0,
      'status': 'COMPLETED',
      'transaction_reference': '',
      'notes': '',
      'created_at': '2026-12-05T17:42:23.606962Z',
    },
  ],
  'created_at': '2026-12-05T17:42:23.332850Z',
};

void main() {
  group('Order parsing', () {
    final o = OrderModels.order(orderJson());

    test('maps header, money and status', () {
      expect(o.number, 'ORD-20261205-0001');
      expect(o.branchId, 'br1');
      expect(o.type, OrderType.dineIn);
      expect(o.payable.api, '84.00');
      expect(o.paid.api, '30.00');
      expect(o.due.api, '54.00');
      expect(o.paymentStatus, PaymentStatus.partial);
      expect(o.offerCode, 'BURGER10');
    });

    test('tables and occupancy', () {
      expect(o.tableLabel, 'T-1, T-2');
      expect(o.hasOccupiedTables, isTrue);
    });

    test('customer and loyalty points', () {
      expect(o.customer!.name, 'Nadia Islam');
      expect(o.customer!.loyaltyPoints, 50);
    });

    test('line keeps ids for editing and tolerates a null note', () {
      final l = o.items.single;
      expect(l.menuItemId, 'm1');
      expect(l.variantId, 'v1');
      expect(l.comboId, isNull);
      expect(l.note, isNull);
      expect(l.addons.length, 2);
      expect(l.modifiers.single.optionId, 'o1');
      expect(l.kitchenStatus, LineStatus.served);
      expect(l.totalPrice.api, '85.00');
    });

    test('payments', () {
      final p = o.payments.single;
      expect(p.method, PaymentMethod.cash);
      expect(p.isCompleted, isTrue);
      expect(p.amount.api, '30.00');
    });

    test('due never goes negative', () {
      final j = orderJson()..['paid_amount'] = '100.00';
      expect(OrderModels.order(j).due, Money.zero);
    });
  });

  group('Receipt parsing', () {
    test('uses branch-local strings and optional loyalty', () {
      final r = OrderModels.receipt({
        'receipt_number': 'ORD-1',
        'business': {'name': 'Demo', 'logo': null},
        'branch': {'name': 'Gulshan'},
        'currency': {'code': 'BDT', 'symbol': '৳'},
        'ordered_at': '2026-10-22T04:46:39.111734+06:00',
        'order_type_display': 'Dine In',
        'tables': ['T1'],
        'customer': null,
        'items': [
          {
            'name': 'Burger',
            'quantity': 2,
            'unit_price': '350.00',
            'total_price': '800.00',
            'addons': [
              {'name': 'Cheese', 'price': '40.00'},
            ],
            'modifiers': [
              {'group': 'Spice', 'name': 'Hot', 'extra_price': '10.00'},
            ],
          },
        ],
        'subtotal': '1180.00',
        'discount_amount': '80.00',
        'vat_tax_percentage': '5.00',
        'tax_amount': '55.00',
        'total': '1155.00',
        'paid_amount': '1155.00',
        'due_amount': '0.00',
        'payment_status': 'PAID',
        'payments': [
          {
            'method_display': 'Card',
            'amount': '100.00',
            'transaction_reference': 'POS-1',
            'paid_at': '',
          },
        ],
        'loyalty': null,
      });
      expect(r.fmt(r.total), '৳1,155.00');
      expect(r.items.single.modifiers.single, 'Spice: Hot');
      expect(r.pointsEarned, isNull);
      expect(r.customerName, isNull);
      expect(r.payments.single.method, 'Card');
      expect(r.paymentStatus, PaymentStatus.paid);
    });
  });

  group('Request bodies', () {
    test(
      'create order: strings for money, repeated add-on ids, no empty fields',
      () {
        final body = OrderModels.createBody(
          const NewOrder(
            branchId: 'br1',
            type: OrderType.dineIn,
            tableIds: ['t1'],
            customerId: 'cu1',
            guestCount: 2,
            serviceCharge: Money(1000),
            deliveryCharge: Money.zero,
            notes: '  no onion ',
            items: [
              OrderLineInput(
                menuItemId: 'm1',
                variantId: 'v1',
                quantity: 2,
                note: 'well done',
                addonIds: ['a1', 'a1'],
                modifierOptionIds: ['o1'],
              ),
              OrderLineInput(comboId: 'cb1', quantity: 1),
            ],
          ),
        );
        expect(body['branch_id'], 'br1');
        expect(body['order_type'], 'DINE_IN');
        expect(body['table_ids'], ['t1']);
        expect(body['service_charge'], '10.00');
        expect(body.containsKey('delivery_charge'), isFalse); // zero is omitted
        expect(body['notes'], 'no onion');
        final items = body['items'] as List;
        expect(items[0], {
          'menu_item_id': 'm1',
          'variant_id': 'v1',
          'quantity': 2,
          'note': 'well done',
          'addons': [
            {'addon_id': 'a1'},
            {'addon_id': 'a1'},
          ],
          'modifiers': [
            {'modifier_option_id': 'o1'},
          ],
        });
        expect(items[1], {'combo_id': 'cb1', 'quantity': 1});
      },
    );

    test('an offer wins over a manual discount (API allows only one)', () {
      final body = OrderModels.createBody(
        const NewOrder(
          branchId: 'b',
          type: OrderType.takeaway,
          offerId: 'off1',
          manualDiscount: Money(500),
          items: [OrderLineInput(menuItemId: 'm', quantity: 1)],
        ),
      );
      expect(body['offer_id'], 'off1');
      expect(body.containsKey('discount_amount'), isFalse);
    });

    test('seating a reservation sends reservation_id', () {
      final body = OrderModels.createBody(
        const NewOrder(
          branchId: 'b',
          type: OrderType.dineIn,
          tableIds: ['t1'],
          reservationId: 'r1',
          items: [OrderLineInput(menuItemId: 'm', quantity: 1)],
        ),
      );
      expect(body['reservation_id'], 'r1');
    });

    test('patch only sends what changed; items replace all lines', () {
      expect(OrderModels.patchBody(const OrderPatch(notes: 'x')), {
        'notes': 'x',
      });
      final p = OrderModels.patchBody(
        const OrderPatch(
          items: [OrderLineInput(menuItemId: 'm', quantity: 3)],
          clearCustomer: true,
        ),
      );
      expect(p['customer_id'], isNull);
      expect(p.containsKey('customer_id'), isTrue);
      expect((p['items'] as List).length, 1);
    });

    test('payment bodies', () {
      expect(
        OrderModels.paymentBody(
          const MoneyPaymentRequest(
            'o',
            method: PaymentMethod.card,
            amount: Money(10050),
            reference: ' R1 ',
          ),
        ),
        {
          'order_id': 'o',
          'payment_method': 'CARD',
          'amount': '100.50',
          'status': 'COMPLETED',
          'transaction_reference': 'R1',
        },
      );
      expect(
        OrderModels.paymentBody(const PointsPaymentRequest('o', points: 50)),
        {
          'order_id': 'o',
          'payment_method': 'LOYALTY_POINTS',
          'loyalty_points': 50,
        },
      );
      expect(
        OrderModels.paymentBody(
          const SplitPaymentRequest(
            'o',
            points: 200,
            method: PaymentMethod.cash,
          ),
        ),
        {'order_id': 'o', 'loyalty_points': 200, 'payment_method': 'CASH'},
      );
    });
  });
}
