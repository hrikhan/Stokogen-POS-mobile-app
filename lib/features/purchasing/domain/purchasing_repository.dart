import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/network/paginated.dart';
import 'entities.dart';

typedef Result<T> = Future<Either<Failure, T>>;

abstract interface class PurchasingRepository {
  // Suppliers
  Result<Paginated<Supplier>> suppliers({int page = 1, String? search});
  Result<List<Supplier>> allSuppliers();
  Result<Supplier> supplier(String id);
  Result<Supplier> saveSupplier(SupplierDraft draft);
  Result<Unit> deleteSupplier(String id);
  Result<SupplierStatement> statement(
    String supplierId, {
    String? from,
    String? to,
  });

  // Purchase orders
  Result<Paginated<PurchaseOrder>> purchaseOrders({
    int page = 1,
    String? branchId,
    String? supplierId,
    PoStatus? status,
  });
  Result<PurchaseOrder> purchaseOrder(String id);
  Result<PurchaseOrder> savePurchaseOrder(PoDraft draft);
  Result<PurchaseOrder> setPurchaseOrderStatus(String id, PoStatus status);
  Result<Unit> deletePurchaseOrder(String id);

  // Goods received
  Result<Paginated<GoodsReceipt>> goodsReceived({
    int page = 1,
    String? branchId,
    String? purchaseId,
  });
  Result<GoodsReceipt> goodsReceipt(String id);
  Result<GoodsReceipt> receiveGoods(ReceiveDraft draft);

  // Supplier payments
  Result<Paginated<SupplierPayment>> payments({
    int page = 1,
    String? supplierId,
    String? purchaseOrderId,
    String? status,
  });
  Result<SupplierPayment> createPayment(PaymentDraft draft);
  Result<SupplierPayment> voidPayment(String id, String reason);

  // Recipes
  Result<List<RecipeLine>> recipe(String menuItemId);
  Result<RecipeLine> saveRecipeLine(RecipeDraft draft);
  Result<Unit> deleteRecipeLine(String id);

  // Lookups
  Result<List<IngredientRef>> ingredients();
  Result<List<WarehouseRef>> warehouses(String branchId);
  Result<Paginated<MenuItemRef>> menuItems({
    int page = 1,
    String? branchId,
    String? search,
  });
}
