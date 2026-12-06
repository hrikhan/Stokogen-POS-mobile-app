import 'package:equatable/equatable.dart';

import '../../menu/domain/menu_entities.dart';
import '../../orders/domain/money.dart';
import '../../orders/domain/order_entities.dart';

class CartAddon extends Equatable {
  const CartAddon({
    required this.id,
    required this.name,
    required this.price,
    this.count = 1,
  });
  final String id;
  final String name;
  final Money price;

  /// Per unit of the line.
  final int count;

  @override
  List<Object?> get props => [id, name, price, count];
}

class CartModifier extends Equatable {
  const CartModifier({
    required this.optionId,
    required this.group,
    required this.name,
    required this.extraPrice,
  });
  final String optionId;
  final String group;
  final String name;
  final Money extraPrice;

  @override
  List<Object?> get props => [optionId, group, name, extraPrice];
}

/// One cart line. Works for new menu lines and for lines loaded from an
/// existing order (edit mode), where only ids and display data are known.
class CartLine extends Equatable {
  const CartLine({
    required this.key,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    this.menuItemId,
    this.variantId,
    this.comboId,
    this.variantName,
    this.addons = const [],
    this.modifiers = const [],
    this.note = '',
  });

  /// Unique within the cart; identical configurations share the same line.
  final String key;
  final String name;
  final String? variantName;
  final String? menuItemId;
  final String? variantId;
  final String? comboId;

  /// Variant / combo price, excluding add-ons and modifier extras.
  final Money unitPrice;
  final int quantity;
  final List<CartAddon> addons;
  final List<CartModifier> modifiers;
  final String note;

  Money get extrasPerUnit {
    var m = Money.zero;
    for (final a in addons) {
      m = m + a.price * a.count;
    }
    for (final x in modifiers) {
      m = m + x.extraPrice;
    }
    return m;
  }

  /// Server rule: (variant price + addons + modifier extras) × quantity.
  Money get unitTotal => unitPrice + extrasPerUnit;
  Money get total => unitTotal * quantity;

  CartLine copyWith({int? quantity, String? note}) => CartLine(
    key: key,
    name: name,
    variantName: variantName,
    menuItemId: menuItemId,
    variantId: variantId,
    comboId: comboId,
    unitPrice: unitPrice,
    quantity: quantity ?? this.quantity,
    addons: addons,
    modifiers: modifiers,
    note: note ?? this.note,
  );

  OrderLineInput toInput() => OrderLineInput(
    menuItemId: menuItemId,
    variantId: variantId,
    comboId: comboId,
    quantity: quantity,
    note: note,
    addonIds: [
      for (final a in addons)
        for (var i = 0; i < a.count; i++) a.id,
    ],
    modifierOptionIds: [for (final m in modifiers) m.optionId],
  );

  /// Same product configuration (ignores quantity) -> can be merged.
  static String configKey({
    String? menuItemId,
    String? variantId,
    String? comboId,
    required List<CartAddon> addons,
    required List<CartModifier> modifiers,
    required String note,
  }) {
    final a = (addons.map((e) => '${e.id}x${e.count}').toList()..sort()).join(
      ',',
    );
    final m = (modifiers.map((e) => e.optionId).toList()..sort()).join(',');
    return '${comboId ?? menuItemId}|${variantId ?? ''}|$a|$m|${note.trim().toLowerCase()}';
  }

  /// Build from an existing order line (edit mode).
  factory CartLine.fromOrderLine(OrderLine l) {
    final counts = <String, CartAddon>{};
    for (final a in l.addons) {
      final cur = counts[a.addonId];
      counts[a.addonId] = CartAddon(
        id: a.addonId,
        name: a.name,
        price: a.price,
        count: (cur?.count ?? 0) + 1,
      );
    }
    final addons = counts.values.toList();
    final modifiers = [
      for (final m in l.modifiers)
        CartModifier(
          optionId: m.optionId,
          group: m.group,
          name: m.name,
          extraPrice: m.extraPrice,
        ),
    ];
    final note = l.note ?? '';
    return CartLine(
      key: configKey(
        menuItemId: l.menuItemId,
        variantId: l.variantId,
        comboId: l.comboId,
        addons: addons,
        modifiers: modifiers,
        note: note,
      ),
      name: l.name,
      menuItemId: l.menuItemId,
      variantId: l.variantId,
      comboId: l.comboId,
      unitPrice: l.unitPrice,
      quantity: l.quantity,
      addons: addons,
      modifiers: modifiers,
      note: note,
    );
  }

  @override
  List<Object?> get props => [
    key,
    name,
    variantName,
    menuItemId,
    variantId,
    comboId,
    unitPrice,
    quantity,
    addons,
    modifiers,
    note,
  ];
}

/// Client-side estimate shown before the server prices the order.
class CartTotals extends Equatable {
  const CartTotals({
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.serviceCharge,
    required this.deliveryCharge,
  });

  final Money subtotal;
  final Money discount;
  final Money tax;
  final Money serviceCharge;
  final Money deliveryCharge;

  Money get total => subtotal - discount + tax + serviceCharge + deliveryCharge;

  @override
  List<Object?> get props => [
    subtotal,
    discount,
    tax,
    serviceCharge,
    deliveryCharge,
  ];
}

/// Discount an offer gives on [subtotal] (zero when below its minimum).
Money offerDiscount(Offer o, Money subtotal) {
  final min = Money.parse(o.minOrderAmount);
  if (min.isPositive && subtotal.cents < min.cents) return Money.zero;
  var d = o.type == OfferType.percent
      ? subtotal.percent(o.discountValue)
      : Money.parse(o.discountValue);
  final cap = Money.parse(o.maxDiscount);
  if (cap.isPositive) d = d.min(cap);
  return d.min(subtotal);
}

/// Mirrors server pricing: VAT = (subtotal − discount) × branch VAT %.
CartTotals estimateTotals({
  required List<CartLine> lines,
  Offer? offer,
  Money manualDiscount = Money.zero,
  String vatPercent = '0.00',
  Money serviceCharge = Money.zero,
  Money deliveryCharge = Money.zero,
}) {
  var subtotal = Money.zero;
  for (final l in lines) {
    subtotal = subtotal + l.total;
  }
  final discount = offer != null
      ? offerDiscount(offer, subtotal)
      : manualDiscount.min(subtotal).max(Money.zero);
  final tax = (subtotal - discount).percent(vatPercent);
  return CartTotals(
    subtotal: subtotal,
    discount: discount,
    tax: tax,
    serviceCharge: serviceCharge,
    deliveryCharge: deliveryCharge,
  );
}
