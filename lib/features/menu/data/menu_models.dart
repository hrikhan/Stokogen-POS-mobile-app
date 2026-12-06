import '../../../core/network/paginated.dart';
import '../domain/menu_entities.dart';

/// JSON -> entity mapping for the menu feature.
class MenuModels {
  const MenuModels._();

  static MenuCategory category(JsonMap j) => MenuCategory(
    id: j['id'] as String,
    name: (j['name'] ?? '') as String,
    description: (j['description'] ?? '') as String,
    sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
    isActive: j['is_active'] != false,
    availableFrom: j['available_from'] as String?,
    availableTo: j['available_to'] as String?,
  );

  static MenuVariant variant(JsonMap j) => MenuVariant(
    id: j['id'] as String,
    name: (j['name'] ?? '') as String,
    sku: (j['sku'] ?? '') as String,
    basePrice: '${j['base_price'] ?? '0.00'}',
    discountPrice: j['discount_price'] == null
        ? null
        : '${j['discount_price']}',
    finalPrice: '${j['final_price'] ?? j['base_price'] ?? '0.00'}',
    isAvailable: j['is_available'] != false,
    isDefault: j['is_default'] == true,
  );

  static MenuAddon addon(JsonMap j) => MenuAddon(
    id: j['id'] as String,
    name: (j['name'] ?? '') as String,
    price: '${j['price'] ?? '0.00'}',
    maxQuantity: (j['max_quantity'] as num?)?.toInt() ?? 1,
    isAvailable: j['is_available'] != false,
  );

  static ModifierOption option(JsonMap j) => ModifierOption(
    id: j['id'] as String,
    name: (j['name'] ?? '') as String,
    extraPrice: '${j['extra_price'] ?? '0.00'}',
    isDefault: j['is_default'] == true,
    isAvailable: j['is_available'] != false,
  );

  static ModifierGroup group(JsonMap j) => ModifierGroup(
    id: j['id'] as String,
    name: (j['name'] ?? '') as String,
    isRequired: j['is_required'] == true,
    minSelect: (j['min_select'] as num?)?.toInt() ?? 0,
    maxSelect: (j['max_select'] as num?)?.toInt() ?? 0,
    options: _list(j['options']).map(option).toList(),
  );

  static MenuItem item(JsonMap j) {
    final cat = j['category'];
    return MenuItem(
      id: j['id'] as String,
      name: (j['name'] ?? '') as String,
      categoryId: cat is Map ? '${cat['id']}' : '${j['category_id'] ?? ''}',
      categoryName: cat is Map ? '${cat['name'] ?? ''}' : '',
      sku: (j['sku'] ?? '') as String,
      description: (j['description'] ?? '') as String,
      imageUrl: j['image'] as String?,
      preparationTime: (j['preparation_time'] as num?)?.toInt(),
      isAvailable: j['is_available'] != false,
      isActive: j['is_active'] != false,
      isFeatured: j['is_featured'] == true,
      variants: _list(j['variants']).map(variant).toList(),
      addons: _list(j['addons']).map(addon).toList(),
      modifierGroups: _list(j['modifier_groups']).map(group).toList(),
    );
  }

  static Combo combo(JsonMap j) => Combo(
    id: j['id'] as String,
    name: (j['name'] ?? '') as String,
    description: (j['description'] ?? '') as String,
    imageUrl: j['image'] as String?,
    comboPrice: '${j['combo_price'] ?? '0.00'}',
    isAvailable: j['is_available'] != false,
    isActive: j['is_active'] != false,
    validFrom: _date(j['valid_from']),
    validTo: _date(j['valid_to']),
    lines: _list(j['items']).map(_comboLine).toList(),
  );

  static ComboLine _comboLine(JsonMap j) {
    final mi = j['menu_item'];
    final v = j['variant'];
    final name =
        (mi is Map ? mi['name'] : null) ??
        j['menu_item_name'] ??
        j['item_name'] ??
        j['name'] ??
        'Item';
    return ComboLine(
      itemName: '$name',
      quantity: (j['quantity'] as num?)?.toInt() ?? 1,
      menuItemId: mi is Map
          ? mi['id'] as String?
          : (mi is String ? mi : j['menu_item_id'] as String?),
      variantName: v is Map
          ? v['name'] as String?
          : j['variant_name'] as String?,
    );
  }

  static Offer offer(JsonMap j) => Offer(
    id: j['id'] as String,
    title: (j['title'] ?? '') as String,
    code: (j['code'] as String?)?.isEmpty == true ? null : j['code'] as String?,
    type: j['discount_type'] == 'flat' ? OfferType.flat : OfferType.percent,
    discountValue: '${j['discount_value'] ?? '0.00'}',
    minOrderAmount: j['min_order_amount'] == null
        ? null
        : '${j['min_order_amount']}',
    maxDiscount: j['max_discount'] == null ? null : '${j['max_discount']}',
    startAt: _date(j['start_at']),
    endAt: _date(j['end_at']),
    isActive: j['is_active'] != false,
  );

  static List<JsonMap> _list(Object? v) =>
      v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];

  static DateTime? _date(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toLocal() : null;
}
