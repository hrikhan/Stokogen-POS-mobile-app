import 'package:get_it/get_it.dart';

import '../../core/network/dio_client.dart';
import 'data/datasources/inventory_remote_data_source.dart';
import 'data/repositories/inventory_repositories_impl.dart';
import 'domain/repositories/inventory_repositories.dart';
import 'domain/usecases/inventory_usecases.dart';
import 'presentation/bloc/lookup_cubit.dart';

void registerInventoryModule(GetIt sl) {
  sl
    ..registerLazySingleton(
      () => InventoryRemoteDataSource(sl<DioClient>().dio),
    )
    ..registerLazySingleton<StockRepository>(() => StockRepositoryImpl(sl()))
    ..registerLazySingleton<CatalogRepository>(
      () => CatalogRepositoryImpl(sl()),
    )
    ..registerLazySingleton<StockOperationsRepository>(
      () => StockOperationsRepositoryImpl(sl()),
    )
    ..registerLazySingleton<TransferRepository>(
      () => TransferRepositoryImpl(sl()),
    )
    ..registerLazySingleton<WarehouseRepository>(
      () => WarehouseRepositoryImpl(sl()),
    )
    ..registerFactory(
      () => LookupCubit(
        ingredients: sl(),
        warehouses: sl(),
        units: sl(),
        categories: sl(),
      ),
    )
    // use cases
    ..registerLazySingleton(() => GetStocks(sl()))
    ..registerLazySingleton(() => GetStockMovements(sl()))
    ..registerLazySingleton(() => GetUnits(sl()))
    ..registerLazySingleton(() => GetAllUnits(sl()))
    ..registerLazySingleton(() => SaveUnit(sl()))
    ..registerLazySingleton(() => DeleteUnit(sl()))
    ..registerLazySingleton(() => GetCategories(sl()))
    ..registerLazySingleton(() => GetAllCategories(sl()))
    ..registerLazySingleton(() => SaveCategory(sl()))
    ..registerLazySingleton(() => DeleteCategory(sl()))
    ..registerLazySingleton(() => GetIngredients(sl()))
    ..registerLazySingleton(() => GetAllIngredients(sl()))
    ..registerLazySingleton(() => SaveIngredient(sl()))
    ..registerLazySingleton(() => DeleteIngredient(sl()))
    ..registerLazySingleton(() => GetAdjustments(sl()))
    ..registerLazySingleton(() => CreateAdjustment(sl()))
    ..registerLazySingleton(() => GetWastages(sl()))
    ..registerLazySingleton(() => CreateWastage(sl()))
    ..registerLazySingleton(() => GetConsumptions(sl()))
    ..registerLazySingleton(() => CreateConsumption(sl()))
    ..registerLazySingleton(() => GetTransfers(sl()))
    ..registerLazySingleton(() => CreateTransfer(sl()))
    ..registerLazySingleton(() => CompleteTransfer(sl()))
    ..registerLazySingleton(() => DeleteTransfer(sl()))
    ..registerLazySingleton(() => GetWarehouses(sl()))
    ..registerLazySingleton(() => GetAllWarehouses(sl()))
    ..registerLazySingleton(() => SaveWarehouse(sl()))
    ..registerLazySingleton(() => DeleteWarehouse(sl()));
}
