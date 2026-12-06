import '../../../../core/network/paginated.dart';
import '../../domain/entities/report_entities.dart';

List<JsonMap> _list(Object? v) => (v as List? ?? const []).cast<JsonMap>();
String _s(Object? v, [String d = '0.00']) => v == null ? d : '$v';
int _i(Object? v) => (v as num?)?.toInt() ?? 0;

ReportCurrency currencyFrom(Object? raw) {
  if (raw is Map) {
    return ReportCurrency(
      code: _s(raw['code'], ''),
      symbol: _s(raw['symbol'], ''),
    );
  }
  return const ReportCurrency();
}

SalesReport salesFrom(JsonMap d) {
  final s = (d['summary'] as Map? ?? const {}).cast<String, dynamic>();
  return SalesReport(
    summary: SalesSummary(
      orders: _i(s['orders']),
      grossSales: _s(s['gross_sales']),
      discount: _s(s['discount']),
      tax: _s(s['tax']),
      serviceCharge: _s(s['service_charge']),
      deliveryCharge: _s(s['delivery_charge']),
      netSales: _s(s['net_sales']),
      paid: _s(s['paid']),
      outstanding: _s(s['outstanding']),
      averageOrderValue: _s(s['average_order_value']),
    ),
    series: _list(d['series'])
        .map(
          (e) => SalesPoint(
            period: _s(e['period'], ''),
            orders: _i(e['orders']),
            netSales: _s(e['net_sales']),
          ),
        )
        .toList(),
    byOrderType: _list(d['by_order_type'])
        .map(
          (e) => BreakdownRow(
            label: _s(e['order_type'], ''),
            orders: _i(e['orders']),
            amount: _s(e['net_sales']),
          ),
        )
        .toList(),
    byPaymentStatus: _list(d['by_payment_status'])
        .map(
          (e) => BreakdownRow(
            label: _s(e['payment_status'], ''),
            orders: _i(e['orders']),
          ),
        )
        .toList(),
    byBranch: _list(d['by_branch'])
        .map(
          (e) => BreakdownRow(
            label: _s(e['branch_name'], ''),
            orders: _i(e['orders']),
            amount: _s(e['net_sales']),
          ),
        )
        .toList(),
    currency: currencyFrom(d['currency']),
  );
}

PaymentsReport paymentsFrom(JsonMap d) {
  final t = (d['totals'] as Map? ?? const {}).cast<String, dynamic>();
  return PaymentsReport(
    payments: _i(t['payments']),
    completed: _s(t['completed']),
    pending: _s(t['pending']),
    refunded: _s(t['refunded']),
    failed: _s(t['failed']),
    byMethod: _list(d['by_method'])
        .map(
          (e) => PaymentMethodStat(
            method: _s(e['payment_method'], ''),
            count: _i(e['count']),
            completed: _s(e['completed']),
            pending: _s(e['pending']),
            refunded: _s(e['refunded']),
            failed: _s(e['failed']),
          ),
        )
        .toList(),
    currency: currencyFrom(d['currency']),
  );
}

TopItemsReport topItemsFrom(JsonMap d) => TopItemsReport(
  items: _list(d['items'])
      .map(
        (e) => TopItem(
          name: _s(e['item_name'], ''),
          quantity: _i(e['quantity']),
          revenue: _s(e['revenue']),
          orders: _i(e['orders']),
        ),
      )
      .toList(),
  currency: currencyFrom(d['currency']),
);

InventoryReport inventoryFrom(JsonMap d) => InventoryReport(
  stockValue: _s(d['stock_value']),
  byWarehouse: _list(d['by_warehouse'])
      .map(
        (e) => WarehouseValue(
          warehouse: _s(e['warehouse_name'], ''),
          branch: _s(e['branch_name'], ''),
          items: _i(e['items']),
          stockValue: _s(e['stock_value']),
        ),
      )
      .toList(),
  lowStock: _list(d['low_stock'])
      .map(
        (e) => LowStockRow(
          ingredient: _s(e['ingredient_name'], ''),
          unit: _s(e['unit'], ''),
          warehouse: _s(e['warehouse_name'], ''),
          quantity: _s(e['quantity'], '0'),
          reorderLevel: _s(e['reorder_level'], '0'),
        ),
      )
      .toList(),
  movements: _list(d['movements'])
      .map(
        (e) => MovementRow(
          type: _s(e['movement_type'], ''),
          count: _i(e['count']),
          value: _s(e['value']),
        ),
      )
      .toList(),
  topWastage: _list(d['top_wastage'])
      .map(
        (e) => WastageRow(
          ingredient: _s(e['ingredient_name'], ''),
          unit: _s(e['unit'], ''),
          quantity: _s(e['quantity'], '0'),
          value: _s(e['value']),
        ),
      )
      .toList(),
  currency: currencyFrom(d['currency']),
);

PurchasesReport purchasesFrom(JsonMap d) {
  final s = (d['summary'] as Map? ?? const {}).cast<String, dynamic>();
  return PurchasesReport(
    purchaseOrders: _i(s['purchase_orders']),
    total: _s(s['total']),
    paid: _s(s['paid']),
    due: _s(s['due']),
    bySupplier: _list(d['by_supplier'])
        .map(
          (e) => SupplierPurchase(
            supplier: _s(e['supplier_name'], ''),
            purchaseOrders: _i(e['purchase_orders']),
            total: _s(e['total']),
            paid: _s(e['paid']),
            due: _s(e['due']),
          ),
        )
        .toList(),
    byStatus: _list(d['by_status'])
        .map(
          (e) => StatusTotal(
            status: _s(e['status'], ''),
            purchaseOrders: _i(e['purchase_orders']),
            total: _s(e['total']),
          ),
        )
        .toList(),
    currency: currencyFrom(d['currency']),
  );
}
