import 'package:equatable/equatable.dart';

/// Inclusive date range sent to reports as `YYYY-MM-DD` (branch local dates).
class DateRange extends Equatable {
  const DateRange(this.from, this.to);

  final DateTime from;
  final DateTime to;

  factory DateRange.today() {
    final n = DateTime.now();
    final d = DateTime(n.year, n.month, n.day);
    return DateRange(d, d);
  }

  /// Last [days] days including today.
  factory DateRange.lastDays(int days) {
    final n = DateTime.now();
    final end = DateTime(n.year, n.month, n.day);
    return DateRange(end.subtract(Duration(days: days - 1)), end);
  }

  static String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get fromParam => _fmt(from);
  String get toParam => _fmt(to);
  int get days => to.difference(from).inDays + 1;

  @override
  List<Object?> get props => [fromParam, toParam];
}

class ReportCurrency extends Equatable {
  const ReportCurrency({this.code = '', this.symbol = ''});
  final String code;
  final String symbol;

  @override
  List<Object?> get props => [code, symbol];
}

// ---- Sales
class SalesSummary {
  const SalesSummary({
    required this.orders,
    required this.grossSales,
    required this.discount,
    required this.tax,
    required this.serviceCharge,
    required this.deliveryCharge,
    required this.netSales,
    required this.paid,
    required this.outstanding,
    required this.averageOrderValue,
  });

  final int orders;
  final String grossSales, discount, tax, serviceCharge, deliveryCharge;
  final String netSales, paid, outstanding, averageOrderValue;
}

class SalesPoint {
  const SalesPoint({
    required this.period,
    required this.orders,
    required this.netSales,
  });
  final String period;
  final int orders;
  final String netSales;
}

/// Generic "label + orders + optional amount" row used by breakdown lists.
class BreakdownRow {
  const BreakdownRow({required this.label, required this.orders, this.amount});
  final String label;
  final int orders;
  final String? amount;
}

class SalesReport {
  const SalesReport({
    required this.summary,
    required this.series,
    required this.byOrderType,
    required this.byPaymentStatus,
    required this.byBranch,
    required this.currency,
  });

  final SalesSummary summary;
  final List<SalesPoint> series;
  final List<BreakdownRow> byOrderType;
  final List<BreakdownRow> byPaymentStatus;
  final List<BreakdownRow> byBranch;
  final ReportCurrency currency;

  bool get isEmpty => summary.orders == 0;
}

enum SalesGroupBy { day, week, month }

// ---- Payments
class PaymentMethodStat {
  const PaymentMethodStat({
    required this.method,
    required this.count,
    required this.completed,
    required this.pending,
    required this.refunded,
    required this.failed,
  });
  final String method;
  final int count;
  final String completed, pending, refunded, failed;
}

class PaymentsReport {
  const PaymentsReport({
    required this.payments,
    required this.completed,
    required this.pending,
    required this.refunded,
    required this.failed,
    required this.byMethod,
    required this.currency,
  });
  final int payments;
  final String completed, pending, refunded, failed;
  final List<PaymentMethodStat> byMethod;
  final ReportCurrency currency;

  bool get isEmpty => payments == 0;
}

// ---- Top items
class TopItem {
  const TopItem({
    required this.name,
    required this.quantity,
    required this.revenue,
    required this.orders,
  });
  final String name;
  final int quantity;
  final String revenue;
  final int orders;
}

enum TopItemsSort { quantity, revenue }

class TopItemsReport {
  const TopItemsReport({required this.items, required this.currency});
  final List<TopItem> items;
  final ReportCurrency currency;
  bool get isEmpty => items.isEmpty;
}

// ---- Inventory
class WarehouseValue {
  const WarehouseValue({
    required this.warehouse,
    required this.branch,
    required this.items,
    required this.stockValue,
  });
  final String warehouse, branch;
  final int items;
  final String stockValue;
}

class LowStockRow {
  const LowStockRow({
    required this.ingredient,
    required this.unit,
    required this.warehouse,
    required this.quantity,
    required this.reorderLevel,
  });
  final String ingredient, unit, warehouse, quantity, reorderLevel;
}

class MovementRow {
  const MovementRow({
    required this.type,
    required this.count,
    required this.value,
  });
  final String type;
  final int count;
  final String value;
}

class WastageRow {
  const WastageRow({
    required this.ingredient,
    required this.unit,
    required this.quantity,
    required this.value,
  });
  final String ingredient, unit, quantity, value;
}

class InventoryReport {
  const InventoryReport({
    required this.stockValue,
    required this.byWarehouse,
    required this.lowStock,
    required this.movements,
    required this.topWastage,
    required this.currency,
  });
  final String stockValue;
  final List<WarehouseValue> byWarehouse;
  final List<LowStockRow> lowStock;
  final List<MovementRow> movements;
  final List<WastageRow> topWastage;
  final ReportCurrency currency;

  bool get isEmpty =>
      byWarehouse.isEmpty &&
      lowStock.isEmpty &&
      movements.isEmpty &&
      topWastage.isEmpty;
}

// ---- Purchases
class SupplierPurchase {
  const SupplierPurchase({
    required this.supplier,
    required this.purchaseOrders,
    required this.total,
    required this.paid,
    required this.due,
  });
  final String supplier;
  final int purchaseOrders;
  final String total, paid, due;
}

class StatusTotal {
  const StatusTotal({
    required this.status,
    required this.purchaseOrders,
    required this.total,
  });
  final String status;
  final int purchaseOrders;
  final String total;
}

class PurchasesReport {
  const PurchasesReport({
    required this.purchaseOrders,
    required this.total,
    required this.paid,
    required this.due,
    required this.bySupplier,
    required this.byStatus,
    required this.currency,
  });
  final int purchaseOrders;
  final String total, paid, due;
  final List<SupplierPurchase> bySupplier;
  final List<StatusTotal> byStatus;
  final ReportCurrency currency;

  bool get isEmpty => purchaseOrders == 0;
}
