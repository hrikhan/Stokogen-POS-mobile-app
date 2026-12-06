import 'package:dartz/dartz.dart';

import '../../../core/network/paginated.dart';
import 'entities.dart';
import 'purchasing_repository.dart';

/// Thin use cases: one per user action. Cubits depend on these only.
class PurchasingUseCases {
  const PurchasingUseCases(this._r);
  final PurchasingRepository _r;

  Result<Paginated<Supplier>> suppliers({int page = 1, String? search}) =>
      _r.suppliers(page: page, search: search);
  Result<List<Supplier>> allSuppliers() => _r.allSuppliers();
  Result<Supplier> supplier(String id) => _r.supplier(id);
  Result<Supplier> saveSupplier(SupplierDraft d) => _r.saveSupplier(d);
  Result<Unit> deleteSupplier(String id) => _r.deleteSupplier(id);
  Result<SupplierStatement> statement(String id, {String? from, String? to}) =>
      _r.statement(id, from: from, to: to);

  Result<Paginated<PurchaseOrder>> purchaseOrders({
    int page = 1,
    String? branchId,
    String? supplierId,
    PoStatus? status,
  }) => _r.purchaseOrders(
    page: page,
    branchId: branchId,
    supplierId: supplierId,
    status: status,
  );
  Result<PurchaseOrder> purchaseOrder(String id) => _r.purchaseOrder(id);
  Result<PurchaseOrder> savePurchaseOrder(PoDraft d) => _r.savePurchaseOrder(d);
  Result<PurchaseOrder> setPoStatus(String id, PoStatus s) =>
      _r.setPurchaseOrderStatus(id, s);
  Result<Unit> deletePurchaseOrder(String id) => _r.deletePurchaseOrder(id);

  Result<Paginated<GoodsReceipt>> goodsReceived({
    int page = 1,
    String? branchId,
    String? purchaseId,
  }) =>
      _r.goodsReceived(page: page, branchId: branchId, purchaseId: purchaseId);
  Result<GoodsReceipt> goodsReceipt(String id) => _r.goodsReceipt(id);
  Result<GoodsReceipt> receiveGoods(ReceiveDraft d) => _r.receiveGoods(d);

  Result<Paginated<SupplierPayment>> payments({
    int page = 1,
    String? supplierId,
    String? purchaseOrderId,
    String? status,
  }) => _r.payments(
    page: page,
    supplierId: supplierId,
    purchaseOrderId: purchaseOrderId,
    status: status,
  );
  Result<SupplierPayment> createPayment(PaymentDraft d) => _r.createPayment(d);
  Result<SupplierPayment> voidPayment(String id, String reason) =>
      _r.voidPayment(id, reason);

  Result<List<RecipeLine>> recipe(String menuItemId) => _r.recipe(menuItemId);
  Result<RecipeLine> saveRecipeLine(RecipeDraft d) => _r.saveRecipeLine(d);
  Result<Unit> deleteRecipeLine(String id) => _r.deleteRecipeLine(id);

  Result<List<IngredientRef>> ingredients() => _r.ingredients();
  Result<List<WarehouseRef>> warehouses(String branchId) =>
      _r.warehouses(branchId);
  Result<Paginated<MenuItemRef>> menuItems({
    int page = 1,
    String? branchId,
    String? search,
  }) => _r.menuItems(page: page, branchId: branchId, search: search);
}
