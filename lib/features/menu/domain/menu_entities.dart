import 'package:equatable/equatable.dart';

class MenuCategory extends Equatable {
  const MenuCategory({
    required this.id,
    required this.name,
    this.description = '',
    this.sortOrder = 0,
    this.isActive = true,
    this.availableFrom,
    this.availableTo,
  });

  final String id;
  final String name;
  final String description;
  final int sortOrder;
  final bool isActive;
  final String? availableFrom;
  final String? availableTo;

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    sortOrder,
    isActive,
    availableFrom,
    availableTo,
  ];
}

class MenuVariant extends Equatable {
  const MenuVariant({
    required this.id,
    required this.name,
    required this.basePrice,
    required this.finalPrice,
    this.discountPrice,
    this.sku = '',
    this.isAvailable = true,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String basePrice;
  final String finalPrice;
  final String? discountPrice;
  final String sku;
  final bool isAvailable;
  final bool isDefault;

  @override
  List<Object?> get props => [
    id,
    name,
    basePrice,
    finalPrice,
    discountPrice,
    sku,
    isAvailable,
    isDefault,
  ];
}

class MenuAddon extends Equatable {
  const MenuAddon({
    required this.id,
    required this.name,
    required this.price,
    this.maxQuantity = 1,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String price;
  final int maxQuantity;
  final bool isAvailable;

  @override
  List<Object?> get props => [id, name, price, maxQuantity, isAvailable];
}

class ModifierOption extends Equatable {
  const ModifierOption({
    required this.id,
    required this.name,
    required this.extraPrice,
    this.isDefault = false,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String extraPrice;
  final bool isDefault;
  final bool isAvailable;

  @override
  List<Object?> get props => [id, name, extraPrice, isDefault, isAvailable];
}

class ModifierGroup extends Equatable {
  const ModifierGroup({
    required this.id,
    required this.name,
    required this.isRequired,
    required this.minSelect,
    required this.maxSelect,
    required this.options,
  });

  final String id;
  final String name;
  final bool isRequired;
  final int minSelect;

  /// 0 = unlimited.
  final int maxSelect;
  final List<ModifierOption> options;

  @override
  List<Object?> get props => [
    id,
    name,
    isRequired,
    minSelect,
    maxSelect,
    options,
  ];
}

class MenuItem extends Equatable {
  const MenuItem({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.sku,
    required this.isAvailable,
    required this.isActive,
    required this.isFeatured,
    this.description = '',
    this.imageUrl,
    this.preparationTime,
    this.variants = const [],
    this.addons = const [],
    this.modifierGroups = const [],
  });

  final String id;
  final String name;
  final String categoryId;
  final String categoryName;
  final String sku;
  final bool isAvailable;
  final bool isActive;
  final bool isFeatured;
  final String description;
  final String? imageUrl;
  final int? preparationTime;
  final List<MenuVariant> variants;
  final List<MenuAddon> addons;
  final List<ModifierGroup> modifierGroups;

  /// Orderable right now (not sold out, not hidden).
  bool get isOrderable => isAvailable && isActive;

  MenuVariant? get defaultVariant {
    if (variants.isEmpty) return null;
    return variants.firstWhere(
      (v) => v.isDefault,
      orElse: () => variants.first,
    );
  }

  /// Lowest variant price (what lists show as "from").
  String? get fromPrice {
    if (variants.isEmpty) return null;
    var best = variants.first;
    for (final v in variants) {
      if ((double.tryParse(v.finalPrice) ?? 0) <
          (double.tryParse(best.finalPrice) ?? 0)) {
        best = v;
      }
    }
    return best.finalPrice;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    categoryId,
    categoryName,
    sku,
    isAvailable,
    isActive,
    isFeatured,
    description,
    imageUrl,
    preparationTime,
    variants,
    addons,
    modifierGroups,
  ];
}

class ComboLine extends Equatable {
  const ComboLine({
    required this.itemName,
    required this.quantity,
    this.menuItemId,
    this.variantName,
  });
  final String itemName;
  final int quantity;
  final String? menuItemId;
  final String? variantName;

  @override
  List<Object?> get props => [itemName, quantity, menuItemId, variantName];
}

class Combo extends Equatable {
  const Combo({
    required this.id,
    required this.name,
    required this.comboPrice,
    required this.isAvailable,
    required this.isActive,
    this.description = '',
    this.imageUrl,
    this.lines = const [],
    this.validFrom,
    this.validTo,
  });

  final String id;
  final String name;
  final String comboPrice;
  final bool isAvailable;
  final bool isActive;
  final String description;
  final String? imageUrl;
  final List<ComboLine> lines;
  final DateTime? validFrom;
  final DateTime? validTo;

  @override
  List<Object?> get props => [
    id,
    name,
    comboPrice,
    isAvailable,
    isActive,
    description,
    imageUrl,
    lines,
    validFrom,
    validTo,
  ];
}

enum OfferType { percent, flat }

class Offer extends Equatable {
  const Offer({
    required this.id,
    required this.title,
    required this.type,
    required this.discountValue,
    required this.isActive,
    this.code,
    this.minOrderAmount,
    this.maxDiscount,
    this.startAt,
    this.endAt,
  });

  final String id;
  final String title;
  final String? code;
  final OfferType type;
  final String discountValue;
  final String? minOrderAmount;
  final String? maxDiscount;
  final DateTime? startAt;
  final DateTime? endAt;
  final bool isActive;

  bool isRunningAt(DateTime now) {
    if (!isActive) return false;
    if (startAt != null && now.isBefore(startAt!)) return false;
    if (endAt != null && now.isAfter(endAt!)) return false;
    return true;
  }

  @override
  List<Object?> get props => [
    id,
    title,
    code,
    type,
    discountValue,
    minOrderAmount,
    maxDiscount,
    startAt,
    endAt,
    isActive,
  ];
}

/// Input for create/update of an item. [basePrice] is only used on create
/// (it becomes the default variant "Regular").
class MenuItemDraft extends Equatable {
  const MenuItemDraft({
    required this.name,
    required this.sku,
    required this.categoryId,
    this.description = '',
    this.preparationTime,
    this.isAvailable = true,
    this.isActive = true,
    this.isFeatured = false,
    this.basePrice,
  });

  final String name;
  final String sku;
  final String categoryId;
  final String description;
  final int? preparationTime;
  final bool isAvailable;
  final bool isActive;
  final bool isFeatured;
  final String? basePrice;

  @override
  List<Object?> get props => [
    name,
    sku,
    categoryId,
    description,
    preparationTime,
    isAvailable,
    isActive,
    isFeatured,
    basePrice,
  ];
}

class MenuCategoryDraft extends Equatable {
  const MenuCategoryDraft({
    required this.name,
    this.description = '',
    this.sortOrder = 0,
    this.isActive = true,
  });
  final String name;
  final String description;
  final int sortOrder;
  final bool isActive;

  @override
  List<Object?> get props => [name, description, sortOrder, isActive];
}
