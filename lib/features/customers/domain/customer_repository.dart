import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/network/paginated.dart';
import 'customer_entities.dart';

abstract interface class CustomerRepository {
  Future<Either<Failure, Paginated<Customer>>> getCustomers(
    String branchId, {
    String search = '',
    int page = 1,
  });
  Future<Either<Failure, Customer>> getCustomer(String id);
  Future<Either<Failure, Customer>> saveCustomer(
    String branchId,
    CustomerDraft draft, {
    String? customerId,
  });
  Future<Either<Failure, Unit>> deleteCustomer(String id);

  Future<Either<Failure, LoyaltySettings>> getLoyaltySettings();
  Future<Either<Failure, Paginated<LoyaltyTransaction>>> getLoyaltyTransactions(
    String customerId, {
    int page = 1,
  });
  Future<Either<Failure, LoyaltyTransaction>> adjustLoyalty(
    String customerId, {
    required int points,
    required String note,
  });
}
