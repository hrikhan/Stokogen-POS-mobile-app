import 'package:dartz/dartz.dart' hide Order;

import '../../../core/error/failures.dart';
import '../../../core/network/paginated.dart';
import 'order_entities.dart';
import 'order_repository.dart';

class GetOrders {
  const GetOrders(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Paginated<Order>>> call(
    OrderQuery q, {
    int page = 1,
  }) => _r.getOrders(q, page: page);
}

class GetOrder {
  const GetOrder(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Order>> call(String id) => _r.getOrder(id);
}

/// Used by POS to place an order.
class CreateOrder {
  const CreateOrder(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Order>> call(NewOrder o) => _r.createOrder(o);
}

class UpdateOrder {
  const UpdateOrder(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Order>> call(String id, OrderPatch p) =>
      _r.updateOrder(id, p);
}

class DeleteOrder {
  const DeleteOrder(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.deleteOrder(id);
}

class ReleaseOrderTables {
  const ReleaseOrderTables(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Unit>> call(String orderId) =>
      _r.releaseTables(orderId);
}

class GetReceipt {
  const GetReceipt(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Receipt>> call(String orderId) =>
      _r.getReceipt(orderId);
}

class EmailReceipt {
  const EmailReceipt(this._r);
  final OrderRepository _r;
  Future<Either<Failure, String>> call(String orderId, {String? email}) =>
      _r.emailReceipt(orderId, email: email);
}

class AddPayment {
  const AddPayment(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Unit>> call(PaymentRequest r) => _r.addPayment(r);
}

class RefundPayment {
  const RefundPayment(this._r);
  final OrderRepository _r;
  Future<Either<Failure, Unit>> call(String paymentId) =>
      _r.refundPayment(paymentId);
}
