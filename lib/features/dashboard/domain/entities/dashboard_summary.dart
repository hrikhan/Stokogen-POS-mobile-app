import '../../../reports/domain/entities/report_entities.dart';

class TodaySales {
  const TodaySales({
    required this.orders,
    required this.netSales,
    required this.paid,
    required this.outstanding,
    required this.averageOrderValue,
    required this.collected,
    required this.discount,
  });
  final int orders;
  final String netSales,
      paid,
      outstanding,
      averageOrderValue,
      collected,
      discount;
}

class TableCounts {
  const TableCounts({
    required this.total,
    required this.occupied,
    required this.reserved,
    required this.available,
  });
  final int total, occupied, reserved, available;
}

class ReservationCounts {
  const ReservationCounts({
    required this.total,
    required this.upcoming,
    required this.seated,
    required this.noShow,
  });
  final int total, upcoming, seated, noShow;
}

class KitchenCounts {
  const KitchenCounts({
    required this.newTickets,
    required this.accepted,
    required this.inProgress,
    required this.ready,
  });
  final int newTickets, accepted, inProgress, ready;

  int get active => newTickets + accepted + inProgress + ready;
}

class DashboardTopItem {
  const DashboardTopItem({
    required this.name,
    required this.quantity,
    required this.revenue,
  });
  final String name;
  final int quantity;
  final String revenue;
}

class DashboardSummary {
  const DashboardSummary({
    required this.today,
    required this.yesterdayNetSales,
    required this.yesterdayOrders,
    required this.openOrders,
    required this.openOrdersDue,
    required this.tables,
    required this.reservations,
    required this.kitchen,
    required this.lowStockCount,
    required this.topItems,
    required this.currency,
  });

  final TodaySales today;
  final String yesterdayNetSales;
  final int yesterdayOrders;
  final int openOrders;
  final String openOrdersDue;
  final TableCounts tables;
  final ReservationCounts reservations;
  final KitchenCounts kitchen;
  final int lowStockCount;
  final List<DashboardTopItem> topItems;
  final ReportCurrency currency;
}
