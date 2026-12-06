import 'package:dartz/dartz.dart' hide Order;

import '../../../core/error/failures.dart';
import '../../../core/network/paginated.dart';
import 'order_entities.dart';

abstract interface class OrderRepository {
  Future<Either<Failure, Paginated<Order>>> getOrders(
    OrderQuery query, {
    int page = 1,
  });
  Future<Either<Failure, Order>> getOrder(String id);
  Future<Either<Failure, Order>> createOrder(NewOrder order);
  Future<Either<Failure, Order>> updateOrder(String id, OrderPatch patch);
  Future<Either<Failure, Unit>> deleteOrder(String id);
  Future<Either<Failure, Unit>> releaseTables(String orderId);

  Future<Either<Failure, Receipt>> getReceipt(String orderId);
  Future<Either<Failure, String>> emailReceipt(String orderId, {String? email});

  /// Creates the payment(s) and returns nothing; callers refetch the order.
  Future<Either<Failure, Unit>> addPayment(PaymentRequest request);
  Future<Either<Failure, Unit>> refundPayment(String paymentId);
}
