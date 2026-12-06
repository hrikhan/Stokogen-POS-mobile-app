import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/network/paginated.dart';
import 'package:stokogen_mobile/features/superadmin_platform/presentation/bloc/paged_list_cubit.dart';

Paginated<int> _page(List<int> items, {int page = 1, bool next = false}) =>
    Paginated(items: items, count: items.length, page: page, hasNext: next);

void main() {
  blocTest<PagedListCubit<int>, PagedState<int>>(
    'load success -> loading then success',
    build: () => PagedListCubit<int>((p, s, f) async => Right(_page([1, 2]))),
    act: (c) => c.load(),
    expect: () => [
      isA<PagedState<int>>().having(
        (s) => s.status,
        'status',
        PagedStatus.loading,
      ),
      isA<PagedState<int>>()
          .having((s) => s.status, 'status', PagedStatus.success)
          .having((s) => s.items, 'items', [1, 2]),
    ],
  );

  blocTest<PagedListCubit<int>, PagedState<int>>(
    'empty result -> empty status',
    build: () => PagedListCubit<int>((p, s, f) async => Right(_page([]))),
    act: (c) => c.load(),
    verify: (c) => expect(c.state.status, PagedStatus.empty),
  );

  blocTest<PagedListCubit<int>, PagedState<int>>(
    'failure -> error status with message',
    build: () =>
        PagedListCubit<int>((p, s, f) async => const Left(NetworkFailure())),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.status, PagedStatus.error);
      expect(c.state.error, isNotNull);
    },
  );

  test('loadMore appends the next page', () async {
    final cubit = PagedListCubit<int>(
      (p, s, f) async =>
          Right(p == 1 ? _page([1], next: true) : _page([2], page: 2)),
    );
    await cubit.load();
    await cubit.loadMore();
    expect(cubit.state.items, [1, 2]);
    expect(cubit.state.hasNext, isFalse);
  });

  test('setFilter reloads with filter and clears when empty', () async {
    Map<String, String>? seen;
    final cubit = PagedListCubit<int>((p, s, f) async {
      seen = f;
      return Right(_page([1]));
    });
    await cubit.setFilter('action', 'A,B');
    expect(seen, {'action': 'A,B'});
    await cubit.setFilter('action', '');
    expect(seen, isEmpty);
  });

  test('mutate success refreshes list and emits success feedback', () async {
    var loads = 0;
    final cubit = PagedListCubit<int>((p, s, f) async {
      loads++;
      return Right(_page([1]));
    });
    await cubit.load();
    final ok = await cubit.mutate(
      () async => const Right(unit),
      success: 'Done',
    );
    expect(ok, isTrue);
    expect(loads, 2);
    expect(cubit.state.feedback?.message, 'Done');
    expect(cubit.state.feedback?.isError, isFalse);
  });

  test('mutate failure keeps list and reports the error', () async {
    var loads = 0;
    final cubit = PagedListCubit<int>((p, s, f) async {
      loads++;
      return Right(_page([1]));
    });
    await cubit.load();
    final ok = await cubit.mutate(
      () async => const Left(ValidationFailure('Code already exists')),
      success: 'Done',
    );
    expect(ok, isFalse);
    expect(loads, 1);
    expect(cubit.state.feedback?.message, 'Code already exists');
    expect(cubit.state.feedback?.isError, isTrue);
    expect(cubit.state.mutating, isFalse);
  });
}
