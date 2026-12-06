import '../../../../core/network/paginated.dart';
import '../../../reports/data/models/report_mappers.dart';
import '../../domain/entities/dashboard_summary.dart';

int _i(Object? v) => (v as num?)?.toInt() ?? 0;
String _s(Object? v) => v == null ? '0.00' : '$v';
JsonMap _m(Object? v) => (v as Map? ?? const {}).cast<String, dynamic>();

DashboardSummary dashboardFrom(JsonMap d) {
  final t = _m(d['sales_today']);
  final y = _m(d['sales_yesterday']);
  final open = _m(d['open_orders']);
  final tb = _m(d['tables']);
  final rs = _m(d['reservations_today']);
  final k = _m(d['kitchen']);
  return DashboardSummary(
    today: TodaySales(
      orders: _i(t['orders']),
      netSales: _s(t['net_sales']),
      paid: _s(t['paid']),
      outstanding: _s(t['outstanding']),
      averageOrderValue: _s(t['average_order_value']),
      collected: _s(t['collected']),
      discount: _s(t['discount']),
    ),
    yesterdayNetSales: _s(y['net_sales']),
    yesterdayOrders: _i(y['orders']),
    openOrders: _i(open['count']),
    openOrdersDue: _s(open['due']),
    tables: TableCounts(
      total: _i(tb['total']),
      occupied: _i(tb['occupied']),
      reserved: _i(tb['reserved']),
      available: _i(tb['available']),
    ),
    reservations: ReservationCounts(
      total: _i(rs['total']),
      upcoming: _i(rs['upcoming']),
      seated: _i(rs['seated']),
      noShow: _i(rs['no_show']),
    ),
    kitchen: KitchenCounts(
      newTickets: _i(k['new']),
      accepted: _i(k['accepted']),
      inProgress: _i(k['in_progress']),
      ready: _i(k['ready']),
    ),
    lowStockCount: _i(d['low_stock_count']),
    topItems: ((d['top_items_today'] as List?) ?? const [])
        .cast<JsonMap>()
        .map(
          (e) => DashboardTopItem(
            name: '${e['item_name'] ?? ''}',
            quantity: _i(e['quantity']),
            revenue: _s(e['revenue']),
          ),
        )
        .toList(),
    currency: currencyFrom(d['currency']),
  );
}
