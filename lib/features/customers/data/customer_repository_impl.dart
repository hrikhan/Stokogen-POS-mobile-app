import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/guard.dart';
import '../../../core/network/paginated.dart';
import '../domain/customer_entities.dart';
import '../domain/customer_repository.dart';
import 'customer_remote_data_source.dart';

class CustomerRepositoryImpl implements CustomerRepository {
  const CustomerRepositoryImpl(this._remote);
  final CustomerRemoteDataSource _remote;

  @override
  Future<Either<Failure, Paginated<Customer>>> getCustomers(
    String branchId, {
    String search = '',
    int page = 1,
  }) => guardCall(() => _remote.list(branchId, search, page));

  @override
  Future<Either<Failure, Customer>> getCustomer(String id) =>
      guardCall(() => _remote.get(id));

  @override
  Future<Either<Failure, Customer>> saveCustomer(
    String branchId,
    CustomerDraft d, {
    String? customerId,
  }) => guardCall(() {
    // Email/phone are unique per branch: never send blanks.
    final body = <String, dynamic>{
      'full_name': d.fullName,
      if (d.email.isNotEmpty) 'email': d.email,
      if (d.phone.isNotEmpty) 'phone': d.phone,
      'address': d.address,
    };
    return customerId == null
        ? _remote.create({'branch_id': branchId, ...body})
        : _remote.update(customerId, body);
  });

  @override
  Future<Either<Failure, Unit>> deleteCustomer(String id) =>
      guardCall(() async {
        await _remote.delete(id);
        return unit;
      });

  @override
  Future<Either<Failure, LoyaltySettings>> getLoyaltySettings() =>
      guardCall(_remote.settings);

  @override
  Future<Either<Failure, Paginated<LoyaltyTransaction>>> getLoyaltyTransactions(
    String customerId, {
    int page = 1,
  }) => guardCall(() => _remote.transactions(customerId, page));

  @override
  Future<Either<Failure, LoyaltyTransaction>> adjustLoyalty(
    String customerId, {
    required int points,
    required String note,
  }) => guardCall(() => _remote.adjust(customerId, points, note));
}
