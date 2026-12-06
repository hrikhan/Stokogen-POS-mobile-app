import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/features/menu/domain/menu_entities.dart';
import 'package:stokogen_mobile/features/orders/domain/money.dart';
import 'package:stokogen_mobile/features/pos/domain/cart.dart';
import 'package:stokogen_mobile/features/pos/domain/item_selection.dart';

MenuItem burger() => const MenuItem(
  id: 'item1',
  name: 'Burger',
  categoryId: 'c1',
  categoryName: 'Burgers',
  sku: 'B1',
  isAvailable: true,
  isActive: true,
  isFeatured: false,
  variants: [
    MenuVariant(
      id: 'v-reg',
      name: 'Regular',
      basePrice: '10.00',
      finalPrice: '10.00',
      isDefault: true,
    ),
    MenuVariant(
      id: 'v-lg',
      name: 'Large',
      basePrice: '15.00',
      finalPrice: '15.00',
    ),
  ],
  addons: [
    MenuAddon(id: 'a-cheese', name: 'Cheese', price: '1.00', maxQuantity: 3),
  ],
  modifierGroups: [
    ModifierGroup(
      id: 'g-spice',
      name: 'Spice',
      isRequired: true,
      minSelect: 1,
      maxSelect: 1,
      options: [
        ModifierOption(
          id: 'o-mild',
          name: 'Mild',
          extraPrice: '0.00',
          isDefault: true,
        ),
        ModifierOption(id: 'o-hot', name: 'Hot', extraPrice: '2.00'),
      ],
    ),
    ModifierGroup(
      id: 'g-sauce',
      name: 'Sauce',
      isRequired: false,
      minSelect: 0,
      maxSelect: 2,
      options: [
        ModifierOption(id: 's1', name: 'Mayo', extraPrice: '0.50'),
        ModifierOption(id: 's2', name: 'Ketchup', extraPrice: '0.50'),
        ModifierOption(id: 's3', name: 'BBQ', extraPrice: '0.75'),
      ],
    ),
  ],
);

void main() {
  group('ItemSelection', () {
    test('starts with default variant and default modifier', () {
      final s = ItemSelection.initial(burger());
      expect(s.variantId, 'v-reg');
      expect(s.modifierIds, {'o-mild'});
      expect(s.validate(burger()), isNull);
    });

    test('single-select group behaves like radios', () {
      final item = burger();
      var s = ItemSelection.initial(item);
      final spice = item.modifierGroups.first;
      s = s.toggleModifier(spice, spice.options[1]);
      expect(s.modifierIds, {'o-hot'});
    });

    test('required group cannot be left empty', () {
      final item = burger();
      var s = ItemSelection.initial(item);
      final spice = item.modifierGroups.first;
      s = s.toggleModifier(spice, spice.options.first); // un-select the default
      expect(s.validate(item), contains('Spice'));
    });

    test('multi-select respects the max', () {
      final item = burger();
      var s = ItemSelection.initial(item);
      final sauce = item.modifierGroups[1];
      s = s
          .toggleModifier(sauce, sauce.options[0])
          .toggleModifier(sauce, sauce.options[1]);
      s = s.toggleModifier(sauce, sauce.options[2]); // over the cap: ignored
      expect(s.selectedIn(sauce), 2);
      expect(s.modifierIds.contains('s3'), isFalse);
    });

    test('add-on count is clamped to its max', () {
      final item = burger();
      final s = ItemSelection.initial(item).withAddon(item.addons.first, 9);
      expect(s.addonCounts['a-cheese'], 3);
      expect(s.withAddon(item.addons.first, 0).addonCounts, isEmpty);
    });

    test('unit total = variant + addons + modifier extras', () {
      final item = burger();
      var s = ItemSelection.initial(
        item,
      ).copyWith(variantId: 'v-lg').withAddon(item.addons.first, 2);
      s = s.toggleModifier(
        item.modifierGroups.first,
        item.modifierGroups.first.options[1],
      ); // Hot +2
      expect(s.unitTotal(item).api, '19.00'); // 15 + 2*1 + 2
    });

    test('line converts to API input with repeated add-on ids', () {
      final item = burger();
      final s = ItemSelection.initial(item)
          .withAddon(item.addons.first, 2)
          .copyWith(quantity: 3, note: ' no onion ');
      final input = s.toLine(item).toInput();
      expect(input.menuItemId, 'item1');
      expect(input.variantId, 'v-reg');
      expect(input.quantity, 3);
      expect(input.addonIds, ['a-cheese', 'a-cheese']);
      expect(input.modifierOptionIds, ['o-mild']);
      expect(input.note, 'no onion');
    });

    test('identical configurations share a key; different notes do not', () {
      final item = burger();
      final a = ItemSelection.initial(item).toLine(item);
      final b = ItemSelection.initial(item).toLine(item);
      final c = ItemSelection.initial(
        item,
      ).copyWith(note: 'extra crispy').toLine(item);
      expect(a.key, b.key);
      expect(a.key, isNot(c.key));
    });

    test('quick add only when nothing needs choosing', () {
      expect(ItemSelection.isQuickAdd(burger()), isFalse);
      const plain = MenuItem(
        id: 'x',
        name: 'Water',
        categoryId: 'c',
        categoryName: 'Drinks',
        sku: 'W',
        isAvailable: true,
        isActive: true,
        isFeatured: false,
        variants: [
          MenuVariant(
            id: 'v',
            name: 'Std',
            basePrice: '1.00',
            finalPrice: '1.00',
            isDefault: true,
          ),
        ],
      );
      expect(ItemSelection.isQuickAdd(plain), isTrue);
    });
  });

  group('estimateTotals', () {
    const line = CartLine(
      key: 'k',
      name: 'Burger',
      unitPrice: Money(10000),
      quantity: 2,
    );

    test('subtotal, VAT and charges add up like the server', () {
      final t = estimateTotals(
        lines: [line],
        vatPercent: '5.00',
        serviceCharge: const Money(1000),
        deliveryCharge: const Money(2000),
      );
      expect(t.subtotal.api, '200.00');
      expect(t.tax.api, '10.00');
      expect(t.total.api, '240.00'); // 200 + 10 VAT + 10 service + 20 delivery
    });

    test('percent offer is capped and VAT applies after discount', () {
      const offer = Offer(
        id: 'o',
        title: '50%',
        type: OfferType.percent,
        discountValue: '50.00',
        maxDiscount: '60.00',
        isActive: true,
      );
      final t = estimateTotals(
        lines: [line],
        offer: offer,
        vatPercent: '10.00',
      );
      expect(t.discount.api, '60.00'); // 50% of 200 = 100, capped at 60
      expect(t.tax.api, '14.00'); // (200-60) * 10%
      expect(t.total.api, '154.00');
    });

    test('offer below its minimum order gives nothing', () {
      const offer = Offer(
        id: 'o',
        title: 'Min',
        type: OfferType.flat,
        discountValue: '30.00',
        minOrderAmount: '500.00',
        isActive: true,
      );
      expect(offerDiscount(offer, const Money(20000)), Money.zero);
      expect(offerDiscount(offer, const Money(50000)).api, '30.00');
    });

    test('flat offer never exceeds the subtotal', () {
      const offer = Offer(
        id: 'o',
        title: 'Big',
        type: OfferType.flat,
        discountValue: '999.00',
        isActive: true,
      );
      expect(offerDiscount(offer, const Money(20000)).api, '200.00');
    });

    test('manual discount is clamped to the subtotal', () {
      final t = estimateTotals(
        lines: [line],
        manualDiscount: const Money(99999),
      );
      expect(t.discount.api, '200.00');
      expect(t.total, Money.zero);
    });
  });

  test('combo line uses the combo price and id', () {
    const combo = Combo(
      id: 'cb',
      name: 'Lunch',
      comboPrice: '12.50',
      isAvailable: true,
      isActive: true,
    );
    final l = comboLine(combo, quantity: 2);
    expect(l.total.api, '25.00');
    expect(l.toInput().comboId, 'cb');
    expect(l.toInput().menuItemId, isNull);
  });
}
