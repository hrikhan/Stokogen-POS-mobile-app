import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import 'data/datasources/billing_remote_data_source.dart';
import 'data/repositories/billing_repositories_impl.dart';
import 'domain/entities/business.dart';
import 'domain/entities/invoice.dart';
import 'domain/repositories/billing_repositories.dart';
import 'domain/usecases/billing_usecases.dart';
import 'presentation/bloc/business_detail_cubit.dart';
import 'presentation/bloc/filters.dart';
import 'presentation/bloc/income_cubit.dart';
import 'presentation/bloc/invoice_detail_cubit.dart';
import 'presentation/bloc/overview_cubit.dart';
import 'presentation/bloc/paged_cubit.dart';
import 'presentation/bloc/register_business_cubit.dart';
import 'presentation/pages/business_detail_page.dart';
import 'presentation/pages/invoice_detail_page.dart';
import 'presentation/pages/invoices_page.dart';
import 'presentation/pages/payments_page.dart';
import 'presentation/pages/register_business_page.dart';

void registerSuperadminBillingModule(GetIt sl) {
  sl
    // data
    ..registerLazySingleton(() => BillingRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<PlatformRepository>(
      () => PlatformRepositoryImpl(sl()),
    )
    ..registerLazySingleton<BusinessRepository>(
      () => BusinessRepositoryImpl(sl()),
    )
    ..registerLazySingleton<InvoiceRepository>(
      () => InvoiceRepositoryImpl(sl()),
    )
    // use cases
    ..registerLazySingleton(() => GetRevenue(sl()))
    ..registerLazySingleton(() => GetOverview(sl()))
    ..registerLazySingleton(() => ExportPaymentsCsv(sl()))
    ..registerLazySingleton(() => ListBusinesses(sl()))
    ..registerLazySingleton(() => GetBusinessInsights(sl()))
    ..registerLazySingleton(() => GetPlans(sl()))
    ..registerLazySingleton(() => GetTimeZones(sl()))
    ..registerLazySingleton(() => GetCurrencies(sl()))
    ..registerLazySingleton(() => ChangeSubscription(sl()))
    ..registerLazySingleton(() => GrantTrial(sl()))
    ..registerLazySingleton(() => ExtendSubscription(sl()))
    ..registerLazySingleton(() => SuspendBusiness(sl()))
    ..registerLazySingleton(() => ReactivateBusiness(sl()))
    ..registerLazySingleton(() => ResendLoginDetails(sl()))
    ..registerLazySingleton(() => RegisterBusiness(sl()))
    ..registerLazySingleton(() => ListInvoices(sl()))
    ..registerLazySingleton(() => GetInvoice(sl()))
    ..registerLazySingleton(() => RecordPayment(sl()))
    ..registerLazySingleton(() => RecordRefund(sl()))
    ..registerLazySingleton(() => VoidInvoice(sl()))
    ..registerLazySingleton(() => SendInvoice(sl()))
    ..registerLazySingleton(() => PrintInvoice(sl()))
    ..registerLazySingleton(() => ListPayments(sl()))
    // presentation
    ..registerFactory(() => IncomeCubit(sl(), sl()))
    ..registerFactory(() => OverviewCubit(sl()))
    ..registerFactory(() => RegisterBusinessCubit(sl(), sl(), sl(), sl()))
    ..registerFactory<PagedCubit<BusinessSummary, BusinessFilter>>(() {
      final list = sl<ListBusinesses>();
      return PagedCubit<BusinessSummary, BusinessFilter>(
        (page, f) => list(page: page, search: f.search, status: f.status),
        const BusinessFilter(),
      );
    })
    ..registerFactory<PagedCubit<PaymentEntry, PaymentsFilter>>(() {
      final list = sl<ListPayments>();
      return PagedCubit<PaymentEntry, PaymentsFilter>(
        (page, f) => list(page: page, kind: f.kind, search: f.search),
        const PaymentsFilter(),
      );
    })
    ..registerFactoryParam<
      PagedCubit<Invoice, InvoiceFilter>,
      InvoiceFilter,
      void
    >((initial, _) {
      final list = sl<ListInvoices>();
      return PagedCubit<Invoice, InvoiceFilter>(
        (page, f) => list(page: page, filter: f),
        initial,
      );
    })
    ..registerFactoryParam<BusinessDetailCubit, String, void>(
      (id, _) => BusinessDetailCubit(
        id,
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
      ),
    )
    ..registerFactoryParam<InvoiceDetailCubit, String, void>(
      (id, _) => InvoiceDetailCubit(id, sl(), sl(), sl(), sl(), sl(), sl()),
    );
}

/// Full-screen routes pushed above the role shell (Super Admin only).
/// `register` must come before `:id`.
final superadminBillingRoutes = <RouteBase>[
  GoRoute(
    path: '/sa/businesses/register',
    builder: (_, _) => const RegisterBusinessPage(),
  ),
  GoRoute(
    path: '/sa/businesses/:id',
    builder: (_, state) =>
        BusinessDetailPage(businessId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: '/sa/invoices/:id',
    builder: (_, state) =>
        InvoiceDetailPage(invoiceId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: '/sa/plan-requests',
    builder: (_, _) => const InvoicesPage(planRequestsOnly: true),
  ),
  GoRoute(path: '/sa/payments', builder: (_, _) => const PaymentsPage()),
];
