import 'package:equatable/equatable.dart';

import '../../menu/domain/menu_entities.dart';
import '../../orders/domain/money.dart';
import 'cart.dart';

/// User's choices while configuring one menu item (variant, add-ons,
/// modifiers, quantity, note). Immutable; the UI swaps in updated copies.
class ItemSelection extends Equatable {
  const ItemSelection({
    this.variantId,
    this.addonCounts = const {},
    this.modifierIds = const {},
    this.quantity = 1,
    this.note = '',
  });

  /// Default variant + default modifier options pre-selected.
  factory ItemSelection.initial(MenuItem item) {
    final variants = item.variants.where((v) => v.isAvailable).toList();
    final def = variants.isEmpty
        ? null
        : variants.firstWhere((v) => v.isDefault, orElse: () => variants.first);
    final defaults = <String>{
      for (final g in item.modifierGroups)
        for (final o in g.options)
          if (o.isDefault && o.isAvailable) o.id,
    };
    return ItemSelection(variantId: def?.id, modifierIds: defaults);
  }

  final String? variantId;
  final Map<String, int> addonCounts;
  final Set<String> modifierIds;
  final int quantity;
  final String note;

  ItemSelection copyWith({
    String? variantId,
    Map<String, int>? addonCounts,
    Set<String>? modifierIds,
    int? quantity,
    String? note,
  }) => ItemSelection(
    variantId: variantId ?? this.variantId,
    addonCounts: addonCounts ?? this.addonCounts,
    modifierIds: modifierIds ?? this.modifierIds,
    quantity: quantity ?? this.quantity,
    note: note ?? this.note,
  );

  ItemSelection withAddon(MenuAddon a, int count) {
    final max = a.maxQuantity < 1 ? 1 : a.maxQuantity;
    final c = count.clamp(0, max);
    final next = {...addonCounts};
    if (c == 0) {
      next.remove(a.id);
    } else {
      next[a.id] = c;
    }
    return copyWith(addonCounts: next);
  }

  /// Single-select groups behave like radios; multi-select respect the cap.
  ItemSelection toggleModifier(ModifierGroup g, ModifierOption o) {
    final ids = {...modifierIds};
    final groupIds = g.options.map((e) => e.id).toSet();
    if (ids.contains(o.id)) {
      ids.remove(o.id);
    } else {
      final cap = groupCap(g);
      if (cap == 1) {
        ids.removeAll(groupIds);
      } else if (ids.intersection(groupIds).length >= cap) {
        return this; // at max for this group
      }
      ids.add(o.id);
    }
    return copyWith(modifierIds: ids);
  }

  static int groupCap(ModifierGroup g) =>
      g.maxSelect > 0 ? g.maxSelect : g.options.length;
  static int groupMin(ModifierGroup g) =>
      g.minSelect > 0 ? g.minSelect : (g.isRequired ? 1 : 0);

  int selectedIn(ModifierGroup g) =>
      g.options.where((o) => modifierIds.contains(o.id)).length;

  /// First problem preventing "Add to order", or null when valid.
  String? validate(MenuItem item) {
    if (item.variants.isNotEmpty && variantId == null) return 'Choose a size.';
    for (final g in item.modifierGroups) {
      final min = groupMin(g);
      final n = selectedIn(g);
      if (n < min) {
        return 'Choose ${min == 1 ? 'an option' : '$min options'} for “${g.name}”.';
      }
      if (n > groupCap(g)) return 'Too many options for “${g.name}”.';
    }
    if (quantity < 1) return 'Quantity must be at least 1.';
    return null;
  }

  MenuVariant? variantOf(MenuItem item) =>
      item.variants.where((v) => v.id == variantId).firstOrNull;

  List<CartAddon> addonsOf(MenuItem item) => [
    for (final a in item.addons)
      if ((addonCounts[a.id] ?? 0) > 0)
        CartAddon(
          id: a.id,
          name: a.name,
          price: Money.parse(a.price),
          count: addonCounts[a.id]!,
        ),
  ];

  List<CartModifier> modifiersOf(MenuItem item) => [
    for (final g in item.modifierGroups)
      for (final o in g.options)
        if (modifierIds.contains(o.id))
          CartModifier(
            optionId: o.id,
            group: g.name,
            name: o.name,
            extraPrice: Money.parse(o.extraPrice),
          ),
  ];

  /// Price of one unit with the current choices.
  Money unitTotal(MenuItem item) {
    final v = variantOf(item);
    var m = Money.parse(v?.finalPrice);
    for (final a in addonsOf(item)) {
      m = m + a.price * a.count;
    }
    for (final x in modifiersOf(item)) {
      m = m + x.extraPrice;
    }
    return m;
  }

  CartLine toLine(MenuItem item) {
    final v = variantOf(item);
    final addons = addonsOf(item);
    final mods = modifiersOf(item);
    return CartLine(
      key: CartLine.configKey(
        menuItemId: item.id,
        variantId: v?.id,
        addons: addons,
        modifiers: mods,
        note: note,
      ),
      name: item.name,
      variantName: item.variants.length > 1 ? v?.name : null,
      menuItemId: item.id,
      variantId: v?.id,
      unitPrice: Money.parse(v?.finalPrice),
      quantity: quantity,
      addons: addons,
      modifiers: mods,
      note: note.trim(),
    );
  }

  /// True when no choice is needed: add straight to the cart.
  static bool isQuickAdd(MenuItem item) =>
      item.variants.where((v) => v.isAvailable).length <= 1 &&
      item.addons.where((a) => a.isAvailable).isEmpty &&
      item.modifierGroups.every(
        (g) =>
            groupMin(g) == 0 && g.options.where((o) => o.isAvailable).isEmpty,
      );

  @override
  List<Object?> get props => [
    variantId,
    addonCounts,
    modifierIds,
    quantity,
    note,
  ];
}

/// Line for a combo (combos take no modifiers).
CartLine comboLine(Combo c, {int quantity = 1}) => CartLine(
  key: CartLine.configKey(
    comboId: c.id,
    addons: const [],
    modifiers: const [],
    note: '',
  ),
  name: c.name,
  comboId: c.id,
  unitPrice: Money.parse(c.comboPrice),
  quantity: quantity,
);
