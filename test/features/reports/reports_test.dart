import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/reports/data/models/report_mappers.dart';
import 'package:stokogen_mobile/features/reports/domain/entities/report_entities.dart';
import 'package:stokogen_mobile/features/reports/presentation/cubit/report_cubit.dart';
import 'package:stokogen_mobile/features/reports/presentation/widgets/money.dart';

void main() {
  group('Money', () {
    test('formats with thousands separators and symbol', () {
      expect(Money.format('12345.5', '৳'), '৳12,345.50');
      expect(Money.format('0', '৳'), '৳0.00');
      expect(Money.format('-1125.00', '৳'), '-৳1,125.00');
      expect(Money.format(null, '₹'), '₹0.00');
    });
    test('compact', () {
      expect(Money.format('1500', '৳', compact: true), '৳1.5K');
      expect(Money.format('2500000', '৳', compact: true), '৳2.5M');
    });
    test('label', () => expect(Money.label('DINE_IN'), 'Dine in'));
  });

  group('DateRange', () {
    test('params and days', () {
      final r = DateRange(DateTime(2026, 10, 16), DateTime(2026, 10, 22));
      expect(r.fromParam, '2026-10-16');
      expect(r.toParam, '2026-10-22');
      expect(r.days, 7);
    });
    test(
      'lastDays(30) covers 30 days',
      () => expect(DateRange.lastDays(30).days, 30),
    );
  });

  group('mappers', () {
    test('sales report from API sample', () {
      final r = salesFrom({
        'summary': {
          'orders': 2,
          'gross_sales': '1240.00',
          'net_sales': '1218.00',
          'paid': '1155.00',
          'outstanding': '63.00',
          'average_order_value': '609.00',
        },
        'series': [
          {'period': '2026-10-22', 'orders': 2, 'net_sales': '1218.00'},
        ],
        'by_order_type': [
          {'order_type': 'DINE_IN', 'orders': 1, 'net_sales': '1155.00'},
        ],
        'currency': {'code': 'BDT', 'symbol': '৳'},
      });
      expect(r.summary.orders, 2);
      expect(r.series.single.netSales, '1218.00');
      expect(r.byOrderType.single.label, 'DINE_IN');
      expect(r.currency.symbol, '৳');
      expect(r.isEmpty, isFalse);
    });

    test('empty sales report is empty', () {
      expect(
        salesFrom({
          'summary': {'orders': 0},
        }).isEmpty,
        isTrue,
      );
    });

    test('payments, top items, inventory, purchases', () {
      expect(
        paymentsFrom({
          'totals': {'payments': 3, 'completed': '10.00'},
          'by_method': [],
        }).completed,
        '10.00',
      );
      expect(
        topItemsFrom({
          'items': [
            {
              'item_name': 'Burger',
              'quantity': 2,
              'revenue': '800.00',
              'orders': 1,
            },
          ],
        }).items.single.name,
        'Burger',
      );
      final inv = inventoryFrom({
        'stock_value': '5570.00',
        'low_stock': [
          {
            'ingredient_name': 'Bun',
            'unit': 'pc',
            'warehouse_name': 'W',
            'quantity': '22.000',
            'reorder_level': '30.000',
          },
        ],
      });
      expect(inv.lowStock.single.ingredient, 'Bun');
      expect(inv.isEmpty, isFalse);
      expect(
        purchasesFrom({
          'summary': {
            'purchase_orders': 1,
            'total': '9600.00',
            'paid': '5000.00',
            'due': '4600.00',
          },
        }).due,
        '4600.00',
      );
    });
  });

  group('ReportCubit', () {
    final range = DateRange(DateTime(2026, 1, 1), DateTime(2026, 1, 7));

    blocTest<ReportCubit<int>, ReportState<int>>(
      'load success',
      build: () => ReportCubit<int>(
        loader: (_) async => const Right(5),
        isEmpty: (d) => d == 0,
        initial: range,
      ),
      act: (c) => c.load(),
      expect: () => [
        isA<ReportState<int>>().having(
          (s) => s.status,
          'status',
          ReportStatus.loading,
        ),
        isA<ReportState<int>>()
            .having((s) => s.status, 'status', ReportStatus.success)
            .having((s) => s.data, 'data', 5),
      ],
    );

    blocTest<ReportCubit<int>, ReportState<int>>(
      'empty data -> empty status',
      build: () => ReportCubit<int>(
        loader: (_) async => const Right(0),
        isEmpty: (d) => d == 0,
        initial: range,
      ),
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<ReportState<int>>().having(
          (s) => s.status,
          'status',
          ReportStatus.empty,
        ),
      ],
    );

    blocTest<ReportCubit<int>, ReportState<int>>(
      'failure on first load -> error',
      build: () => ReportCubit<int>(
        loader: (_) async => const Left(NetworkFailure()),
        isEmpty: (d) => false,
        initial: range,
      ),
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<ReportState<int>>()
            .having((s) => s.status, 'status', ReportStatus.error)
            .having((s) => s.error, 'error', isNotNull),
      ],
    );

    blocTest<ReportCubit<int>, ReportState<int>>(
      'setRange reloads with the new range',
      build: () {
        return ReportCubit<int>(
          loader: (r) async => Right(r.days),
          isEmpty: (d) => false,
          initial: range,
        );
      },
      act: (c) =>
          c.setRange(DateRange(DateTime(2026, 1, 1), DateTime(2026, 1, 3))),
      verify: (c) {
        expect(c.state.data, 3);
        expect(c.state.range.days, 3);
      },
    );

    blocTest<ReportCubit<int>, ReportState<int>>(
      'same range does nothing',
      build: () => ReportCubit<int>(
        loader: (_) async => const Right(1),
        isEmpty: (d) => false,
        initial: range,
      ),
      act: (c) => c.setRange(range),
      expect: () => <ReportState<int>>[],
    );
  });
}
