import 'package:dartz/dartz.dart' hide Order;

import '../../../core/error/failures.dart';
import '../../../core/error/guard.dart';
import '../../../core/network/paginated.dart';
import '../domain/order_entities.dart';
import '../domain/order_repository.dart';
import 'order_remote_data_source.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._remote);
  final OrderRemoteDataSource _remote;

  @override
  Future<Either<Failure, Paginated<Order>>> getOrders(
    OrderQuery query, {
    int page = 1,
  }) => guardCall(() => _remote.list(query, page));

  @override
  Future<Either<Failure, Order>> getOrder(String id) =>
      guardCall(() => _remote.get(id));

  @override
  Future<Either<Failure, Order>> createOrder(NewOrder order) =>
      guardCall(() => _remote.create(order));

  @override
  Future<Either<Failure, Order>> updateOrder(String id, OrderPatch patch) =>
      guardCall(() => _remote.patch(id, patch));

  @override
  Future<Either<Failure, Unit>> deleteOrder(String id) => guardCall(() async {
    await _remote.delete(id);
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> releaseTables(String orderId) =>
      guardCall(() async {
        await _remote.releaseTables(orderId);
        return unit;
      });

  @override
  Future<Either<Failure, Receipt>> getReceipt(String orderId) =>
      guardCall(() => _remote.receipt(orderId));

  @override
  Future<Either<Failure, String>> emailReceipt(
    String orderId, {
    String? email,
  }) => guardCall(() => _remote.emailReceipt(orderId, email));

  @override
  Future<Either<Failure, Unit>> addPayment(PaymentRequest request) =>
      guardCall(() async {
        await _remote.pay(request);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> refundPayment(String paymentId) =>
      guardCall(() async {
        await _remote.refund(paymentId);
        return unit;
      });
}
