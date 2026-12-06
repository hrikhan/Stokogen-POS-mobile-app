import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/dashboard/data/models/dashboard_mapper.dart';
import 'package:stokogen_mobile/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:stokogen_mobile/features/dashboard/domain/usecases/get_dashboard.dart';
import 'package:stokogen_mobile/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:stokogen_mobile/features/reports/domain/entities/report_entities.dart';
import 'package:stokogen_mobile/features/reports/domain/repositories/reports_repository.dart';
import 'package:stokogen_mobile/features/reports/domain/usecases/report_usecases.dart';

class _DashRepo extends Mock implements DashboardRepository {}

class _ReportsRepo extends Mock implements ReportsRepository {}

class _FakeRange extends Fake implements DateRange {}

final _json = {
  'sales_today': {
    'orders': 2,
    'net_sales': '1218.00',
    'paid': '1155.00',
    'outstanding': '63.00',
    'average_order_value': '609.00',
    'collected': '1155.00',
  },
  'sales_yesterday': {'orders': 0, 'net_sales': '0.00'},
  'open_orders': {'count': 1, 'due': '63.00'},
  'tables': {'total': 3, 'occupied': 1, 'reserved': 0, 'available': 2},
  'reservations_today': {'total': 1, 'upcoming': 0, 'seated': 0, 'no_show': 1},
  'kitchen': {'new': 1, 'accepted': 0, 'in_progress': 0, 'ready': 0},
  'low_stock_count': 2,
  'top_items_today': [
    {'item_name': 'Burger', 'quantity': 2, 'revenue': '800.00'},
  ],
  'currency': {'code': 'BDT', 'symbol': '৳'},
};

SalesReport _sales() => salesFromSimple();

SalesReport salesFromSimple() => const SalesReport(
  summary: SalesSummary(
    orders: 1,
    grossSales: '1',
    discount: '0',
    tax: '0',
    serviceCharge: '0',
    deliveryCharge: '0',
    netSales: '1',
    paid: '1',
    outstanding: '0',
    averageOrderValue: '1',
  ),
  series: [],
  byOrderType: [],
  byPaymentStatus: [],
  byBranch: [],
  currency: ReportCurrency(code: 'BDT', symbol: '৳'),
);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeRange());
    registerFallbackValue(SalesGroupBy.day);
  });

  test('dashboard mapper maps the API sample', () {
    final d = dashboardFrom(_json);
    expect(d.today.orders, 2);
    expect(d.tables.occupied, 1);
    expect(d.kitchen.newTickets, 1);
    expect(d.lowStockCount, 2);
    expect(d.topItems.single.name, 'Burger');
    expect(d.currency.symbol, '৳');
    expect(d.openOrdersDue, '63.00');
  });

  group('DashboardCubit', () {
    late _DashRepo dash;
    late _ReportsRepo reports;

    setUp(() {
      dash = _DashRepo();
      reports = _ReportsRepo();
    });

    DashboardCubit build() => DashboardCubit(
      branchId: 'b1',
      getDashboard: GetDashboard(dash),
      getSales: GetSalesReport(reports),
    );

    blocTest<DashboardCubit, DashboardState>(
      'load success fills summary and sales',
      build: () {
        when(
          () => dash.getDashboard(branchId: 'b1'),
        ).thenAnswer((_) async => Right(dashboardFrom(_json)));
        when(
          () => reports.sales(
            branchId: 'b1',
            range: any(named: 'range'),
            groupBy: any(named: 'groupBy'),
          ),
        ).thenAnswer((_) async => Right(_sales()));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, DashboardStatus.success);
        expect(c.state.summary, isNotNull);
        expect(c.state.sales, isNotNull);
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'dashboard failure on first load -> error',
      build: () {
        when(
          () => dash.getDashboard(branchId: 'b1'),
        ).thenAnswer((_) async => const Left(NetworkFailure()));
        when(
          () => reports.sales(
            branchId: 'b1',
            range: any(named: 'range'),
            groupBy: any(named: 'groupBy'),
          ),
        ).thenAnswer((_) async => Right(_sales()));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, DashboardStatus.error);
        expect(c.state.error, isNotNull);
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'sales failure keeps the dashboard usable',
      build: () {
        when(
          () => dash.getDashboard(branchId: 'b1'),
        ).thenAnswer((_) async => Right(dashboardFrom(_json)));
        when(
          () => reports.sales(
            branchId: 'b1',
            range: any(named: 'range'),
            groupBy: any(named: 'groupBy'),
          ),
        ).thenAnswer((_) async => const Left(ServerFailure()));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, DashboardStatus.success);
        expect(c.state.salesError, isNotNull);
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'setRange reloads only sales',
      build: () {
        when(
          () => reports.sales(
            branchId: 'b1',
            range: any(named: 'range'),
            groupBy: any(named: 'groupBy'),
          ),
        ).thenAnswer((_) async => Right(_sales()));
        return build();
      },
      act: (c) => c.setRange(DateRange.lastDays(30)),
      verify: (c) {
        expect(c.state.range.days, 30);
        expect(c.state.salesLoading, isFalse);
        verifyNever(() => dash.getDashboard(branchId: any(named: 'branchId')));
      },
    );
  });
}
