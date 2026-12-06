import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/network/paginated.dart';
import 'customer_entities.dart';
import 'customer_repository.dart';

/// Used by the customer list and by POS to attach a customer to an order.
class SearchCustomers {
  const SearchCustomers(this._r);
  final CustomerRepository _r;
  Future<Either<Failure, Paginated<Customer>>> call(
    String branchId, {
    String search = '',
    int page = 1,
  }) => _r.getCustomers(branchId, search: search, page: page);
}

class GetCustomer {
  const GetCustomer(this._r);
  final CustomerRepository _r;
  Future<Either<Failure, Customer>> call(String id) => _r.getCustomer(id);
}

class SaveCustomer {
  const SaveCustomer(this._r);
  final CustomerRepository _r;
  Future<Either<Failure, Customer>> call(
    String branchId,
    CustomerDraft d, {
    String? customerId,
  }) => _r.saveCustomer(branchId, d, customerId: customerId);
}

class DeleteCustomer {
  const DeleteCustomer(this._r);
  final CustomerRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.deleteCustomer(id);
}

class GetLoyaltySettings {
  const GetLoyaltySettings(this._r);
  final CustomerRepository _r;
  Future<Either<Failure, LoyaltySettings>> call() => _r.getLoyaltySettings();
}

class GetLoyaltyTransactions {
  const GetLoyaltyTransactions(this._r);
  final CustomerRepository _r;
  Future<Either<Failure, Paginated<LoyaltyTransaction>>> call(
    String customerId, {
    int page = 1,
  }) => _r.getLoyaltyTransactions(customerId, page: page);
}

class AdjustLoyaltyPoints {
  const AdjustLoyaltyPoints(this._r);
  final CustomerRepository _r;
  Future<Either<Failure, LoyaltyTransaction>> call(
    String customerId, {
    required int points,
    required String note,
  }) => _r.adjustLoyalty(customerId, points: points, note: note);
}
