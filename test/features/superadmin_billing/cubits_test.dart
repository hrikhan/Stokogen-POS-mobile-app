import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/network/paginated.dart';
import 'package:stokogen_mobile/features/superadmin_billing/domain/repositories/billing_repositories.dart';
import 'package:stokogen_mobile/features/superadmin_billing/domain/usecases/billing_usecases.dart';
import 'package:stokogen_mobile/features/superadmin_billing/presentation/bloc/business_detail_cubit.dart';
import 'package:stokogen_mobile/features/superadmin_billing/presentation/bloc/filters.dart';
import 'package:stokogen_mobile/features/superadmin_billing/presentation/bloc/paged_cubit.dart';
import 'package:stokogen_mobile/features/superadmin_billing/presentation/format.dart';

class _BizRepo extends Mock implements BusinessRepository {}

void main() {
  group('PagedCubit', () {
    blocTest<PagedCubit<int, String>, PagedState<int>>(
      'load -> loading then success',
      build: () => PagedCubit<int, String>(
        (page, f) async => const Right(
          Paginated(items: [1, 2], count: 2, page: 1, hasNext: false),
        ),
        '',
      ),
      act: (c) => c.load(),
      expect: () => [
        isA<PagedState<int>>().having(
          (s) => s.status,
          'status',
          PagedStatus.loading,
        ),
        isA<PagedState<int>>()
            .having((s) => s.items, 'items', [1, 2])
            .having((s) => s.status, 'status', PagedStatus.success),
      ],
    );

    blocTest<PagedCubit<int, String>, PagedState<int>>(
      'empty result -> empty status',
      build: () => PagedCubit<int, String>(
        (p, f) async => const Right(Paginated.empty()),
        '',
      ),
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<PagedState<int>>().having(
          (s) => s.status,
          'status',
          PagedStatus.empty,
        ),
      ],
    );

    blocTest<PagedCubit<int, String>, PagedState<int>>(
      'failure -> error with message',
      build: () => PagedCubit<int, String>(
        (p, f) async => const Left(NetworkFailure()),
        '',
      ),
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<PagedState<int>>()
            .having((s) => s.status, 'status', PagedStatus.error)
            .having((s) => s.error, 'error', isNotNull),
      ],
    );

    test(
      'loadMore appends next page and stops when hasNext is false',
      () async {
        final c = PagedCubit<int, String>((page, f) async {
          return Right(
            page == 1
                ? const Paginated(items: [1], count: 2, page: 1, hasNext: true)
                : const Paginated(
                    items: [2],
                    count: 2,
                    page: 2,
                    hasNext: false,
                  ),
          );
        }, '');
        await c.load();
        await c.loadMore();
        expect(c.state.items, [1, 2]);
        expect(c.state.hasNext, isFalse);
        await c.loadMore(); // no-op
        expect(c.state.items, [1, 2]);
      },
    );

    test('setFilter reloads with the new filter', () async {
      final seen = <String>[];
      final c = PagedCubit<int, BusinessFilter>((page, f) async {
        seen.add(f.search);
        return const Right(
          Paginated(items: [1], count: 1, page: 1, hasNext: false),
        );
      }, const BusinessFilter());
      await c.setFilter(
        const BusinessFilter(search: 'spice', status: 'active'),
      );
      expect(seen, ['spice']);
      expect(c.filter.status, 'active');
    });
  });

  group('BusinessDetailCubit actions', () {
    late _BizRepo repo;
    setUp(() => repo = _BizRepo());

    BusinessDetailCubit make() => BusinessDetailCubit(
      'b1',
      GetBusinessInsights(repo),
      GetPlans(repo),
      ChangeSubscription(repo),
      GrantTrial(repo),
      ExtendSubscription(repo),
      SuspendBusiness(repo),
      ReactivateBusiness(repo),
      ResendLoginDetails(repo),
    );

    test('suspend failure surfaces an error notice and clears busy', () async {
      when(() => repo.suspend('b1', reason: 'x')).thenAnswer(
        (_) async => const Left(ValidationFailure('Already suspended.')),
      );
      final c = make();
      final ok = await c.suspend('x');
      expect(ok, isFalse);
      expect(c.state.busy, isFalse);
      expect(c.state.notice?.message, 'Already suspended.');
      expect(c.state.notice?.error, isTrue);
    });

    test('read-only failure (402) is reported, not swallowed', () async {
      when(
        () => repo.extend('b1', days: 7, reason: null),
      ).thenAnswer((_) async => const Left(ReadOnlyFailure()));
      final c = make();
      expect(await c.extend(days: 7), isFalse);
      expect(c.state.notice?.error, isTrue);
    });

    test('a second action while busy is ignored', () async {
      when(() => repo.resendLogin('b1')).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return const Left(NetworkFailure());
      });
      final c = make();
      final first = c.resendLogin();
      final second = await c.resendLogin();
      expect(second, isFalse);
      await first;
      verify(() => repo.resendLogin('b1')).called(1);
    });
  });

  group('format', () {
    test('formatMoney uses Indian grouping and symbol', () {
      expect(formatMoney('27298.20'), '₹27,298.20');
      expect(formatMoney('1250000.5'), '₹12,50,000.50');
    });

    test('formatCompact', () {
      expect(formatCompact('999.00'), '₹999');
      expect(formatCompact('12500.00'), '₹12.5K');
      expect(formatCompact('250000.00'), '₹2.5L');
    });

    test('platform time is UTC+5:30', () {
      final d = toPlatformTime(DateTime.utc(2026, 11, 16, 19, 14));
      expect(d.hour, 0);
      expect(d.minute, 44);
      expect(d.day, 17);
    });
  });
}
