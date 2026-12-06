import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/features/purchasing/data/models.dart';
import 'package:stokogen_mobile/features/purchasing/domain/entities.dart';

void main() {
  final poJson = <String, dynamic>{
    'id': 'po1',
    'purchase_number': 'PUR-1',
    'branch_id': 'b1',
    'warehouse': {'id': 'w1', 'name': 'Main Store'},
    'warehouse_id': 'w1',
    'supplier': {'id': 's1', 'name': 'Fresh Meat Co.'},
    'supplier_id': 's1',
    'purchase_date': '2026-10-22',
    'expected_delivery_date': null,
    'status': 'PARTIAL_RECEIVED',
    'subtotal': '9500.00',
    'discount_amount': '0.00',
    'tax_amount': '0.00',
    'shipping_charge': '100.00',
    'paid_amount': '5000.00',
    'payable_amount': '9600.00',
    'payment_status': 'PARTIAL',
    'notes': 'Weekly',
    'items': [
      {
        'id': 'i1',
        'ingredient': {
          'id': 'ing1',
          'name': 'Beef mince',
          'unit': {'short_name': 'kg'},
        },
        'ingredient_id': 'ing1',
        'quantity': '10.000',
        'unit_price': '800.00',
        'total_price': '8000.00',
        'received_quantity': '4.000',
        'note': null,
      },
    ],
  };

  test('purchase order parses with computed due and remaining', () {
    final po = PurchasingModels.purchaseOrder(poJson);
    expect(po.status, PoStatus.partialReceived);
    expect(po.status.canReceive, isTrue);
    expect(po.supplierName, 'Fresh Meat Co.');
    expect(po.due, closeTo(4600, 0.001));
    expect(po.items.single.unit, 'kg');
    expect(po.items.single.remaining, closeTo(6, 0.001));
    expect(po.canDelete, isFalse);
  });

  test('po body sends paid_amount only when creating and > 0', () {
    const line = PoLineDraft(
      ingredientId: 'ing1',
      name: 'Beef',
      unit: 'kg',
      quantity: '2.000',
      unitPrice: '800.00',
    );
    const draft = PoDraft(
      branchId: 'b1',
      warehouseId: 'w1',
      supplierId: 's1',
      purchaseDate: '2026-10-22',
      paidAmount: '100.00',
      items: [line],
    );
    expect(
      PurchasingModels.poBody(draft, creating: true)['paid_amount'],
      '100.00',
    );
    expect(
      PurchasingModels.poBody(
        draft,
        creating: false,
      ).containsKey('paid_amount'),
      isFalse,
    );
    const zero = PoDraft(
      branchId: 'b1',
      warehouseId: 'w1',
      supplierId: 's1',
      purchaseDate: '2026-10-22',
      paidAmount: '0.00',
      items: [line],
    );
    expect(
      PurchasingModels.poBody(zero, creating: true).containsKey('paid_amount'),
      isFalse,
    );
  });

  test(
    'payment body: on-account uses supplier_id, PO payment uses purchase_order_id',
    () {
      final onAccount = PurchasingModels.paymentBody(
        const PaymentDraft(
          supplierId: 's1',
          amount: '10.00',
          method: PayMethod.cash,
          date: '2026-10-22',
        ),
      );
      expect(onAccount['supplier_id'], 's1');
      expect(onAccount.containsKey('purchase_order_id'), isFalse);

      final forPo = PurchasingModels.paymentBody(
        const PaymentDraft(
          purchaseOrderId: 'po1',
          supplierId: 's1',
          amount: '10.00',
          method: PayMethod.bankTransfer,
          date: '2026-10-22',
        ),
      );
      expect(forPo['purchase_order_id'], 'po1');
      expect(forPo.containsKey('supplier_id'), isFalse);
      expect(forPo['payment_method'], 'BANK_TRANSFER');
    },
  );

  test('payment and receipt parse; void detected', () {
    final p = PurchasingModels.payment({
      'id': 'p1',
      'payment_number': 'SPY-1',
      'supplier': {'id': 's1', 'name': 'X'},
      'purchase_order': null,
      'amount': '5.00',
      'payment_method': 'CHEQUE',
      'payment_date': '2026-10-22',
      'status': 'VOID',
      'void_reason': 'Entered twice',
    });
    expect(p.isVoid, isTrue);
    expect(p.method, PayMethod.cheque);
    expect(p.purchaseOrderId, isNull);

    final g = PurchasingModels.receipt({
      'id': 'g1',
      'grn_no': 'GRN-1',
      'purchase_ref_id': 'po1',
      'received_date': '2026-10-22',
      'items': [
        {
          'id': 'x',
          'purchase_item_id': 'i1',
          'product': {'name': 'Beef'},
          'received_quantity': '4.000',
          'purchase_price': '800.00',
        },
      ],
    });
    expect(g.items.single.productName, 'Beef');
  });
}
