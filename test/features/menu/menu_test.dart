import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/menu/data/menu_models.dart';
import 'package:stokogen_mobile/features/menu/domain/menu_entities.dart';
import 'package:stokogen_mobile/features/menu/domain/menu_repository.dart';
import 'package:stokogen_mobile/features/menu/domain/menu_usecases.dart';
import 'package:stokogen_mobile/features/menu/presentation/menu_cubit.dart';

class _Repo extends Mock implements MenuRepository {}

const _cat = MenuCategory(id: 'c1', name: 'Burgers');
const _item = MenuItem(
  id: 'i1',
  name: 'Burger',
  categoryId: 'c1',
  categoryName: 'Burgers',
  sku: 'B1',
  isAvailable: true,
  isActive: true,
  isFeatured: false,
  variants: [
    MenuVariant(
      id: 'v1',
      name: 'Regular',
      basePrice: '10.00',
      finalPrice: '10.00',
      isDefault: true,
    ),
    MenuVariant(
      id: 'v2',
      name: 'Large',
      basePrice: '15.00',
      finalPrice: '12.00',
    ),
  ],
);

MenuCubit _cubit(_Repo r) => MenuCubit(
  branchId: 'b1',
  getCategories: GetMenuCategories(r),
  getItems: GetMenuItems(r),
  setAvailability: SetItemAvailability(r),
);

void main() {
  late _Repo repo;
  setUp(() {
    repo = _Repo();
    when(
      () => repo.getCategories('b1', refresh: any(named: 'refresh')),
    ).thenAnswer((_) async => const Right([_cat]));
    when(
      () => repo.getItems('b1', refresh: any(named: 'refresh')),
    ).thenAnswer((_) async => const Right([_item]));
  });

  test('MenuItem prices', () {
    expect(_item.fromPrice, '10.00');
    expect(_item.defaultVariant!.id, 'v1');
    expect(_item.isOrderable, isTrue);
  });

  test('MenuModels.item parses embedded variants and category', () {
    final i = MenuModels.item({
      'id': 'x',
      'name': 'N',
      'sku': 'S',
      'is_available': false,
      'category': {'id': 'c', 'name': 'Cat'},
      'variants': [
        {
          'id': 'v',
          'name': 'R',
          'base_price': '5.00',
          'final_price': '4.00',
          'is_default': true,
        },
      ],
      'modifier_groups': [
        {
          'id': 'g',
          'name': 'Spice',
          'is_required': true,
          'min_select': 1,
          'max_select': 1,
          'options': [
            {'id': 'o', 'name': 'Hot', 'extra_price': '1.00'},
          ],
        },
      ],
    });
    expect(i.categoryName, 'Cat');
    expect(i.isAvailable, isFalse);
    expect(i.variants.single.finalPrice, '4.00');
    expect(i.modifierGroups.single.options.single.extraPrice, '1.00');
  });

  blocTest<MenuCubit, MenuState>(
    'load -> ready with items and categories',
    build: () => _cubit(repo),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.status, MenuStatus.ready);
      expect(c.state.items, [_item]);
      expect(c.state.categories, [_cat]);
    },
  );

  blocTest<MenuCubit, MenuState>(
    'load failure -> error state',
    build: () {
      when(
        () => repo.getItems('b1', refresh: any(named: 'refresh')),
      ).thenAnswer((_) async => const Left(NetworkFailure()));
      return _cubit(repo);
    },
    act: (c) => c.load(),
    verify: (c) => expect(c.state.status, MenuStatus.error),
  );

  blocTest<MenuCubit, MenuState>(
    'search filters visible items',
    build: () => _cubit(repo),
    act: (c) async {
      await c.load();
      c.search('zzz');
    },
    verify: (c) => expect(c.state.visibleItems, isEmpty),
  );

  blocTest<MenuCubit, MenuState>(
    'toggle availability reverts when the API fails',
    build: () {
      when(
        () => repo.setItemAvailability('b1', 'i1', available: false),
      ).thenAnswer((_) async => const Left(ServerFailure()));
      return _cubit(repo);
    },
    act: (c) async {
      await c.load();
      await c.toggleAvailability(_item);
    },
    verify: (c) {
      expect(c.state.items.single.isAvailable, isTrue);
      expect(c.state.toast, isNotNull);
    },
  );

  blocTest<MenuCubit, MenuState>(
    'toggle availability keeps new value on success',
    build: () {
      when(
        () => repo.setItemAvailability('b1', 'i1', available: false),
      ).thenAnswer((_) async => const Right(unit));
      return _cubit(repo);
    },
    act: (c) async {
      await c.load();
      await c.toggleAvailability(_item);
    },
    verify: (c) => expect(c.state.items.single.isAvailable, isFalse),
  );
}
