import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import '../../core/realtime/realtime_service.dart';
import '../customers/domain/customer_usecases.dart';
import 'data/reservation_repository_impl.dart';
import 'domain/reservation_entities.dart';
import 'domain/reservation_repository.dart';
import 'domain/reservation_usecases.dart';
import 'presentation/customer_picker_cubit.dart';
import 'presentation/pages/reservation_form_page.dart';
import 'presentation/pages/reservations_page.dart';
import 'presentation/reservation_form_cubit.dart';
import 'presentation/reservations_cubit.dart';

void registerReservationsModule(GetIt sl) {
  sl
    ..registerLazySingleton<ReservationRepository>(
      () => ReservationRepositoryImpl(sl<DioClient>().dio),
    )
    ..registerLazySingleton(() => GetReservationsForDate(sl()))
    ..registerLazySingleton(() => SaveReservation(sl()))
    ..registerLazySingleton(() => SetReservationStatus(sl()))
    ..registerLazySingleton(() => MarkReservationNoShow(sl()))
    ..registerLazySingleton(() => DeleteReservation(sl()))
    ..registerLazySingleton(() => CheckAvailability(sl()))
    ..registerFactoryParam<ReservationsCubit, String, void>(
      (branchId, _) => ReservationsCubit(
        branchId: branchId,
        getForDate: sl(),
        setStatus: sl(),
        markNoShow: sl(),
        delete: sl(),
        realtime: sl<RealtimeService>(),
      ),
    )
    ..registerFactoryParam<
      ReservationFormCubit,
      ReservationFormArgs,
      ReservationDraft
    >(
      (args, initial) => ReservationFormCubit(
        branchId: args.branchId,
        editing: args.reservation,
        initial: initial,
        save: sl(),
        checkAvailability: sl(),
        customerLabel: args.reservation?.customerId == null
            ? null
            : args.reservation!.displayName,
      ),
    )
    ..registerFactoryParam<CustomerPickerCubit, String, void>(
      (branchId, _) => CustomerPickerCubit(
        branchId: branchId,
        search: sl<SearchCustomers>(),
        save: sl<SaveCustomer>(),
      ),
    );
}

/// `/reservations` is also reachable from More (admin/manager); the cashier
/// has it as a bottom-nav tab.
final List<RouteBase> reservationsRoutes = [
  GoRoute(path: '/reservations', builder: (_, _) => const ReservationsPage()),
  GoRoute(
    path: '/reservations/form',
    builder: (_, state) =>
        ReservationFormPage(args: state.extra! as ReservationFormArgs),
  ),
];
