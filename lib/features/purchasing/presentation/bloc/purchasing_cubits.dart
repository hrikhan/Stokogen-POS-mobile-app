import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import 'base_cubits.dart';

// ---- Lists ------------------------------------------------------------------

class SupplierListCubit extends PagedCubit<Supplier> {
  SupplierListCubit(this._uc);
  final PurchasingUseCases _uc;
  String search = '';

  Future<void> setSearch(String v) {
    search = v.trim();
    return load();
  }

  @override
  Future<Either<Failure, Paginated<Supplier>>> fetch(int page) =>
      _uc.suppliers(page: page, search: search);
}

class PoListCubit extends PagedCubit<PurchaseOrder> {
  PoListCubit(this._uc, {required this.branchId, this.supplierId});
  final PurchasingUseCases _uc;
  final String? branchId;
  final String? supplierId;
  PoStatus? status;

  Future<void> setStatus(PoStatus? s) {
    status = s;
    return load();
  }

  @override
  Future<Either<Failure, Paginated<PurchaseOrder>>> fetch(int page) =>
      _uc.purchaseOrders(
        page: page,
        branchId: branchId,
        supplierId: supplierId,
        status: status,
      );
}

class GrnListCubit extends PagedCubit<GoodsReceipt> {
  GrnListCubit(this._uc, {required this.branchId, this.purchaseId});
  final PurchasingUseCases _uc;
  final String? branchId;
  final String? purchaseId;

  @override
  Future<Either<Failure, Paginated<GoodsReceipt>>> fetch(int page) =>
      _uc.goodsReceived(page: page, branchId: branchId, purchaseId: purchaseId);
}

class PaymentListCubit extends PagedCubit<SupplierPayment> {
  PaymentListCubit(this._uc, {this.supplierId, this.purchaseOrderId});
  final PurchasingUseCases _uc;
  final String? supplierId;
  final String? purchaseOrderId;
  String? status;

  Future<void> setStatus(String? s) {
    status = s;
    return load();
  }

  @override
  Future<Either<Failure, Paginated<SupplierPayment>>> fetch(int page) =>
      _uc.payments(
        page: page,
        supplierId: supplierId,
        purchaseOrderId: purchaseOrderId,
        status: status,
      );

  /// Void a payment, then refetch so balances/status are authoritative.
  Future<String?> voidPayment(String id, String reason) async {
    final r = await _uc.voidPayment(id, reason);
    return r.fold((f) => f.message, (_) {
      refresh();
      return null;
    });
  }
}

class MenuItemPickerCubit extends PagedCubit<MenuItemRef> {
  MenuItemPickerCubit(this._uc, this.branchId);
  final PurchasingUseCases _uc;
  final String? branchId;
  String search = '';

  Future<void> setSearch(String v) {
    search = v.trim();
    return load();
  }

  @override
  Future<Either<Failure, Paginated<MenuItemRef>>> fetch(int page) =>
      _uc.menuItems(page: page, branchId: branchId, search: search);
}

// ---- Single objects / actions ------------------------------------------------

class SupplierDetailCubit extends LoadCubit<Supplier> {
  SupplierDetailCubit(this._uc, this.id) : super(() => _uc.supplier(id));
  final PurchasingUseCases _uc;
  final String id;

  Future<bool> delete() => act(() => _uc.deleteSupplier(id), close: true);
}

class SupplierFormCubit extends LoadCubit<Supplier> {
  SupplierFormCubit(this._uc) : super(null);
  final PurchasingUseCases _uc;

  Future<bool> save(SupplierDraft d) =>
      act(() => _uc.saveSupplier(d), onOk: (s) => s, close: true);
}

class StatementCubit extends LoadCubit<SupplierStatement> {
  StatementCubit(this._uc, this.supplierId) : super(null) {
    emit(const LoadState(status: LoadStatus.loading));
  }
  final PurchasingUseCases _uc;
  final String supplierId;
  String? from;
  String? to;

  @override
  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading));
    final r = await _uc.statement(supplierId, from: from, to: to);
    r.fold(
      (f) => emit(state.copyWith(status: LoadStatus.failure, error: f.message)),
      (s) => emit(LoadState(status: LoadStatus.success, data: s)),
    );
  }

  Future<void> setRange(String? f, String? t) {
    from = f;
    to = t;
    return load();
  }
}

class PoDetailCubit extends LoadCubit<PurchaseOrder> {
  PoDetailCubit(this._uc, this.id) : super(() => _uc.purchaseOrder(id));
  final PurchasingUseCases _uc;
  final String id;

  Future<bool> setStatus(PoStatus s) =>
      act(() => _uc.setPoStatus(id, s), onOk: (po) => po);
  Future<bool> delete() => act(() => _uc.deletePurchaseOrder(id), close: true);
}

/// Lookups + submit for the purchase-order form.
class PoFormData {
  const PoFormData({
    required this.suppliers,
    required this.warehouses,
    required this.ingredients,
    this.existing,
  });
  final List<Supplier> suppliers;
  final List<WarehouseRef> warehouses;
  final List<IngredientRef> ingredients;
  final PurchaseOrder? existing;
}

class PoFormCubit extends LoadCubit<PoFormData> {
  PoFormCubit(PurchasingUseCases uc, {required String branchId, String? editId})
    : _uc = uc,
      super(() async {
        final results = await Future.wait([
          uc.allSuppliers(),
          uc.warehouses(branchId),
          uc.ingredients(),
          if (editId != null) uc.purchaseOrder(editId),
        ]);
        for (final r in results) {
          final f = r.fold<Failure?>((f) => f, (_) => null);
          if (f != null) return Left(f);
        }
        T pick<T>(int i) =>
            results[i].getOrElse(() => throw StateError('unreachable')) as T;
        return Right(
          PoFormData(
            suppliers: pick<List<Supplier>>(0),
            warehouses: pick<List<WarehouseRef>>(1),
            ingredients: pick<List<IngredientRef>>(2),
            existing: editId == null ? null : pick<PurchaseOrder>(3),
          ),
        );
      });

  final PurchasingUseCases _uc;

  Future<bool> submit(PoDraft d) =>
      act(() => _uc.savePurchaseOrder(d), close: true);
}

class ReceiveCubit extends LoadCubit<PurchaseOrder> {
  ReceiveCubit(this._uc, this.purchaseId)
    : super(() => _uc.purchaseOrder(purchaseId));
  final PurchasingUseCases _uc;
  final String purchaseId;

  Future<bool> submit(ReceiveDraft d) =>
      act(() => _uc.receiveGoods(d), close: true);
}

/// Receivable POs for the "Receive goods" picker.
class ReceivablePosCubit extends LoadCubit<List<PurchaseOrder>> {
  ReceivablePosCubit(PurchasingUseCases uc, String? branchId)
    : super(() async {
        final a = await uc.purchaseOrders(
          branchId: branchId,
          status: PoStatus.ordered,
        );
        final b = await uc.purchaseOrders(
          branchId: branchId,
          status: PoStatus.partialReceived,
        );
        return a.fold(
          Left.new,
          (x) => b.fold(Left.new, (y) => Right([...x.items, ...y.items])),
        );
      });
}

class GrnDetailCubit extends LoadCubit<GoodsReceipt> {
  GrnDetailCubit(PurchasingUseCases uc, String id)
    : super(() => uc.goodsReceipt(id));
}

class PaymentFormCubit extends LoadCubit<SupplierPayment> {
  PaymentFormCubit(this._uc) : super(null);
  final PurchasingUseCases _uc;

  Future<bool> submit(PaymentDraft d) =>
      act(() => _uc.createPayment(d), close: true);
}

class RecipeCubit extends LoadCubit<List<RecipeLine>> {
  RecipeCubit(this._uc, this.menuItemId) : super(() => _uc.recipe(menuItemId));
  final PurchasingUseCases _uc;
  final String menuItemId;

  Future<bool> add(RecipeDraft d) =>
      act(() => _uc.saveRecipeLine(d), onOk: (l) => [...?state.data, l]);

  Future<bool> update(RecipeDraft d) => act(
    () => _uc.saveRecipeLine(d),
    onOk: (l) => [
      for (final x in state.data ?? const <RecipeLine>[]) x.id == l.id ? l : x,
    ],
  );

  Future<bool> remove(String id) => act(
    () => _uc.deleteRecipeLine(id),
    onOk: (_) => [
      for (final x in state.data ?? const <RecipeLine>[])
        if (x.id != id) x,
    ],
  );
}

/// Ingredient picker data (shared by recipe editor).
class IngredientsCubit extends LoadCubit<List<IngredientRef>> {
  IngredientsCubit(PurchasingUseCases uc) : super(uc.ingredients);
}
