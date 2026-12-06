import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import 'data/menu_remote_data_source.dart';
import 'data/menu_repository_impl.dart';
import 'domain/menu_entities.dart';
import 'domain/menu_repository.dart';
import 'domain/menu_usecases.dart';
import 'presentation/item_detail_cubit.dart';
import 'presentation/menu_cubit.dart';
import 'presentation/menu_edit_cubit.dart';
import 'presentation/pages/menu_item_detail_page.dart';
import 'presentation/pages/menu_item_form_page.dart';
import 'presentation/pages/menu_page.dart';
import 'presentation/promotions_cubit.dart';

void registerMenuModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => MenuRemoteDataSource(sl<DioClient>().dio))
    // Singleton: holds the per-branch menu cache shared with POS.
    ..registerLazySingleton<MenuRepository>(() => MenuRepositoryImpl(sl()))
    ..registerLazySingleton(() => GetMenuCategories(sl()))
    ..registerLazySingleton(() => GetMenuItems(sl()))
    ..registerLazySingleton(() => GetMenuItemDetail(sl()))
    ..registerLazySingleton(() => GetCombos(sl()))
    ..registerLazySingleton(() => GetOffers(sl()))
    ..registerLazySingleton(() => SetItemAvailability(sl()))
    ..registerLazySingleton(() => SaveMenuItem(sl()))
    ..registerLazySingleton(() => UpdateVariantPrice(sl()))
    ..registerLazySingleton(() => DeleteMenuItem(sl()))
    ..registerLazySingleton(() => SaveMenuCategory(sl()))
    ..registerLazySingleton(() => DeleteMenuCategory(sl()))
    ..registerFactoryParam<MenuCubit, String, void>(
      (branchId, _) => MenuCubit(
        branchId: branchId,
        getCategories: sl(),
        getItems: sl(),
        setAvailability: sl(),
      ),
    )
    ..registerFactoryParam<PromotionsCubit, String, void>(
      (branchId, _) =>
          PromotionsCubit(branchId: branchId, getCombos: sl(), getOffers: sl()),
    )
    ..registerFactoryParam<ItemDetailCubit, String, void>(
      (id, _) => ItemDetailCubit(sl(), id),
    )
    ..registerFactoryParam<MenuEditCubit, String, void>(
      (branchId, _) => MenuEditCubit(
        branchId: branchId,
        saveItem: sl(),
        deleteItem: sl(),
        saveCategory: sl(),
        deleteCategory: sl(),
        updateVariantPrice: sl(),
      ),
    );
}

final List<RouteBase> menuRoutes = [
  GoRoute(path: '/menu', builder: (_, _) => const MenuPage()),
  GoRoute(
    path: '/menu/item-form',
    builder: (_, s) => MenuItemFormPage(item: s.extra as MenuItem?),
  ),
  GoRoute(
    path: '/menu/item/:id',
    builder: (_, s) => MenuItemDetailPage(itemId: s.pathParameters['id']!),
  ),
];
