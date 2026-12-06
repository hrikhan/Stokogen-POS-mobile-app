import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../menu/domain/menu_entities.dart';
import '../../orders/domain/money.dart';
import '../../orders/domain/order_entities.dart';
import '../../orders/domain/order_usecases.dart';
import '../domain/cart.dart';

class CartTable extends Equatable {
  const CartTable({required this.id, required this.number});
  final String id;
  final String number;

  @override
  List<Object?> get props => [id, number];
}

enum CartSubmit { idle, submitting, success, failure }

class CartState extends Equatable {
  const CartState({
    this.branchId = '',
    this.userId = '',
    this.lines = const [],
    this.orderType = OrderType.dineIn,
    this.tables = const [],
    this.customer,
    this.guestCount,
    this.offer,
    this.manualDiscountText = '',
    this.serviceChargeText = '',
    this.deliveryChargeText = '',
    this.notes = '',
    this.deliveryAddress = '',
    this.editing,
    this.tablesChanged = false,
    this.reservationId,
    this.submit = CartSubmit.idle,
    this.result,
    this.error,
  });

  final String branchId;
  final String userId;
  final List<CartLine> lines;
  final OrderType orderType;
  final List<CartTable> tables;
  final OrderCustomer? customer;
  final int? guestCount;
  final Offer? offer;
  final String manualDiscountText;
  final String serviceChargeText;
  final String deliveryChargeText;
  final String notes;
  final String deliveryAddress;

  /// Non-null when editing an existing order.
  final Order? editing;
  final bool tablesChanged;
  final String? reservationId;
  final CartSubmit submit;

  /// Order returned by the server after a successful submit.
  final Order? result;
  final String? error;

  bool get isEditing => editing != null;
  int get itemCount => lines.fold(0, (a, l) => a + l.quantity);
  bool get isEmpty => lines.isEmpty;

  Money get manualDiscount =>
      Money.tryParseInput(manualDiscountText) ?? Money.zero;
  Money get serviceCharge =>
      Money.tryParseInput(serviceChargeText) ?? Money.zero;
  Money get deliveryCharge =>
      Money.tryParseInput(deliveryChargeText) ?? Money.zero;

  CartTotals totals(String vatPercent) => estimateTotals(
    lines: lines,
    offer: offer,
    manualDiscount: manualDiscount,
    vatPercent: vatPercent,
    serviceCharge: serviceCharge,
    deliveryCharge: orderType == OrderType.delivery
        ? deliveryCharge
        : Money.zero,
  );

  CartState copyWith({
    String? branchId,
    String? userId,
    List<CartLine>? lines,
    OrderType? orderType,
    List<CartTable>? tables,
    OrderCustomer? customer,
    bool clearCustomer = false,
    int? guestCount,
    Offer? offer,
    bool clearOffer = false,
    String? manualDiscountText,
    String? serviceChargeText,
    String? deliveryChargeText,
    String? notes,
    String? deliveryAddress,
    bool? tablesChanged,
    String? reservationId,
    CartSubmit? submit,
    Order? result,
    String? error,
  }) => CartState(
    branchId: branchId ?? this.branchId,
    userId: userId ?? this.userId,
    lines: lines ?? this.lines,
    orderType: orderType ?? this.orderType,
    tables: tables ?? this.tables,
    customer: clearCustomer ? null : (customer ?? this.customer),
    guestCount: guestCount ?? this.guestCount,
    offer: clearOffer ? null : (offer ?? this.offer),
    manualDiscountText: manualDiscountText ?? this.manualDiscountText,
    serviceChargeText: serviceChargeText ?? this.serviceChargeText,
    deliveryChargeText: deliveryChargeText ?? this.deliveryChargeText,
    notes: notes ?? this.notes,
    deliveryAddress: deliveryAddress ?? this.deliveryAddress,
    editing: editing,
    tablesChanged: tablesChanged ?? this.tablesChanged,
    reservationId: reservationId ?? this.reservationId,
    submit: submit ?? this.submit,
    result: result ?? this.result,
    error: error,
  );

  @override
  List<Object?> get props => [
    branchId,
    userId,
    lines,
    orderType,
    tables,
    customer,
    guestCount,
    offer,
    manualDiscountText,
    serviceChargeText,
    deliveryChargeText,
    notes,
    deliveryAddress,
    editing,
    tablesChanged,
    reservationId,
    submit,
    result,
    error,
  ];
}

/// Holds the in-progress order. The main POS cart is a long-lived singleton so
/// it survives page rebuilds and the app going to the background; edit mode
/// uses its own instance seeded from the order being edited.
class CartCubit extends Cubit<CartState> {
  CartCubit({
    required CreateOrder createOrder,
    required UpdateOrder updateOrder,
  }) : _create = createOrder,
       _update = updateOrder,
       super(const CartState());

  final CreateOrder _create;
  final UpdateOrder _update;

  /// Drops the cart when the branch or user changed (e.g. after logout).
  void ensureContext({required String branchId, required String userId}) {
    if (state.branchId == branchId && state.userId == userId) return;
    emit(CartState(branchId: branchId, userId: userId));
  }

  /// Seat a reservation: dine-in on its table, linked via reservation_id.
  void seatReservation({required String reservationId, String? tableId}) {
    if (state.reservationId == reservationId) return;
    emit(
      state.copyWith(
        orderType: OrderType.dineIn,
        reservationId: reservationId,
        tables: tableId == null
            ? null
            : [CartTable(id: tableId, number: 'Reserved')],
        tablesChanged: true,
      ),
    );
  }

  /// Seed from an existing order for editing (lines, notes, customer, guests).
  void startEdit(Order order, {required String userId}) {
    emit(
      CartState(
        branchId: order.branchId,
        userId: userId,
        editing: order,
        orderType: order.type,
        lines: [for (final l in order.items) CartLine.fromOrderLine(l)],
        tables: [
          for (final t in order.tables) CartTable(id: t.id, number: t.number),
        ],
        customer: order.customer,
        guestCount: order.guestCount,
        notes: order.notes,
        serviceChargeText: order.serviceCharge.isPositive
            ? order.serviceCharge.api
            : '',
        deliveryChargeText: order.deliveryCharge.isPositive
            ? order.deliveryCharge.api
            : '',
      ),
    );
  }

  // ---- lines
  void addLine(CartLine line) {
    final i = state.lines.indexWhere((l) => l.key == line.key);
    if (i < 0) {
      emit(
        state.copyWith(lines: [...state.lines, line], submit: CartSubmit.idle),
      );
      return;
    }
    final merged = [...state.lines];
    merged[i] = merged[i].copyWith(
      quantity: merged[i].quantity + line.quantity,
    );
    emit(state.copyWith(lines: merged, submit: CartSubmit.idle));
  }

  void setQuantity(String key, int qty) {
    if (qty <= 0) return removeLine(key);
    emit(
      state.copyWith(
        lines: [
          for (final l in state.lines)
            l.key == key ? l.copyWith(quantity: qty) : l,
        ],
      ),
    );
  }

  void removeLine(String key) => emit(
    state.copyWith(lines: state.lines.where((l) => l.key != key).toList()),
  );

  void setLineNote(String key, String note) => emit(
    state.copyWith(
      lines: [
        for (final l in state.lines) l.key == key ? l.copyWith(note: note) : l,
      ],
    ),
  );

  // ---- order details
  void setOrderType(OrderType t) {
    if (state.isEditing) return;
    emit(
      state.copyWith(
        orderType: t,
        tables: t == OrderType.dineIn ? state.tables : const [],
      ),
    );
  }

  void setTables(List<CartTable> t) =>
      emit(state.copyWith(tables: t, tablesChanged: true));
  void setCustomer(OrderCustomer? c) =>
      emit(state.copyWith(customer: c, clearCustomer: c == null));
  void setGuests(int? n) =>
      emit(state.copyWith(guestCount: n == null || n < 1 ? null : n));

  /// Choosing an offer clears any manual discount (the API allows only one).
  void setOffer(Offer? o) => emit(
    state.copyWith(
      offer: o,
      clearOffer: o == null,
      manualDiscountText: o == null ? null : '',
    ),
  );

  void setManualDiscount(String v) =>
      emit(state.copyWith(manualDiscountText: v, clearOffer: true));
  void setServiceCharge(String v) => emit(state.copyWith(serviceChargeText: v));
  void setDeliveryCharge(String v) =>
      emit(state.copyWith(deliveryChargeText: v));
  void setNotes(String v) => emit(state.copyWith(notes: v));
  void setDeliveryAddress(String v) => emit(state.copyWith(deliveryAddress: v));

  void clear() =>
      emit(CartState(branchId: state.branchId, userId: state.userId));

  /// First problem that blocks placing the order, or null.
  String? validate() {
    if (state.lines.isEmpty) return 'Add at least one item.';
    if (state.orderType == OrderType.dineIn && state.tables.isEmpty) {
      return 'Choose a table for dine-in.';
    }
    if (state.orderType == OrderType.delivery &&
        state.deliveryAddress.trim().isEmpty &&
        !state.isEditing) {
      return 'Enter the delivery address.';
    }
    final disc = Money.tryParseInput(state.manualDiscountText);
    if (state.manualDiscountText.trim().isNotEmpty && disc == null) {
      return 'Discount is not a valid amount.';
    }
    return null;
  }

  String _composeNotes() {
    final n = state.notes.trim();
    final addr = state.deliveryAddress.trim();
    if (state.orderType == OrderType.delivery &&
        addr.isNotEmpty &&
        !n.contains(addr)) {
      return n.isEmpty ? 'Deliver to: $addr' : 'Deliver to: $addr\n$n';
    }
    return n;
  }

  Future<void> submit() async {
    final err = validate();
    if (err != null) {
      emit(state.copyWith(submit: CartSubmit.failure, error: err));
      return;
    }
    emit(state.copyWith(submit: CartSubmit.submitting));
    final items = [for (final l in state.lines) l.toInput()];

    final editing = state.editing;
    if (editing != null) {
      final r = await _update(
        editing.id,
        OrderPatch(
          items: items,
          notes: _composeNotes(),
          customerId: state.customer?.id,
          clearCustomer: state.customer == null && editing.customer != null,
          guestCount: state.guestCount,
          tableIds: state.tablesChanged
              ? [for (final t in state.tables) t.id]
              : null,
          offerId: state.offer?.id,
          manualDiscount:
              state.offer == null && state.manualDiscountText.trim().isNotEmpty
              ? state.manualDiscount
              : null,
          serviceCharge: state.serviceCharge,
          deliveryCharge: state.orderType == OrderType.delivery
              ? state.deliveryCharge
              : null,
        ),
      );
      if (isClosed) return;
      r.fold(
        (f) =>
            emit(state.copyWith(submit: CartSubmit.failure, error: f.message)),
        (o) => emit(state.copyWith(submit: CartSubmit.success, result: o)),
      );
      return;
    }

    final r = await _create(
      NewOrder(
        branchId: state.branchId,
        type: state.orderType,
        items: items,
        tableIds: state.orderType == OrderType.dineIn
            ? [for (final t in state.tables) t.id]
            : const [],
        customerId: state.customer?.id,
        guestCount: state.orderType == OrderType.dineIn
            ? state.guestCount
            : null,
        offerId: state.offer?.id,
        manualDiscount:
            state.offer == null && state.manualDiscountText.trim().isNotEmpty
            ? state.manualDiscount
            : null,
        serviceCharge: state.serviceCharge,
        deliveryCharge: state.orderType == OrderType.delivery
            ? state.deliveryCharge
            : null,
        notes: _composeNotes(),
        reservationId: state.reservationId,
      ),
    );
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(submit: CartSubmit.failure, error: f.message)),
      (o) {
        // Clear for the next order but keep `result` for the confirmation page.
        emit(
          CartState(
            branchId: state.branchId,
            userId: state.userId,
            submit: CartSubmit.success,
            result: o,
          ),
        );
      },
    );
  }

  /// Call after the confirmation page consumed [CartState.result].
  void acknowledge() =>
      emit(CartState(branchId: state.branchId, userId: state.userId));
}
