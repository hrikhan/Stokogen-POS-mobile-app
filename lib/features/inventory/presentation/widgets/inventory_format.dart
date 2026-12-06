import 'package:intl/intl.dart';

import '../../domain/entities/inventory_entities.dart';

/// "10.000" -> "10", "1.500" -> "1.5".
String fmtQty(String raw) {
  final n = double.tryParse(raw);
  if (n == null) return raw;
  final s = n.toStringAsFixed(3);
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

String fmtMoney(String raw, [String currency = '']) {
  final n = double.tryParse(raw);
  final v = n == null ? raw : NumberFormat('#,##0.00').format(n);
  return currency.isEmpty ? v : '$currency $v';
}

String fmtDateTime(DateTime? d) =>
    d == null ? '' : DateFormat('d MMM, h:mm a').format(d);

bool isValidDecimal(String s, {bool allowZero = false}) {
  final n = double.tryParse(s.trim());
  return n != null && (allowZero ? n >= 0 : n > 0);
}

String movementLabel(MovementType t) => switch (t) {
  MovementType.purchase => 'Purchase',
  MovementType.sale => 'Sale',
  MovementType.saleReturn => 'Sale return',
  MovementType.consumption => 'Consumption',
  MovementType.wastage => 'Wastage',
  MovementType.transferIn => 'Transfer in',
  MovementType.transferOut => 'Transfer out',
  MovementType.adjustmentIn => 'Adjustment +',
  MovementType.adjustmentOut => 'Adjustment −',
  MovementType.unknown => 'Other',
};

String reasonLabel(AdjustmentReason r) => switch (r) {
  AdjustmentReason.countCorrection => 'Count correction',
  AdjustmentReason.openingStock => 'Opening stock',
  AdjustmentReason.damaged => 'Damaged',
  AdjustmentReason.expired => 'Expired',
  AdjustmentReason.lost => 'Lost',
  AdjustmentReason.found => 'Found',
  AdjustmentReason.other => 'Other',
};

String adjustmentTypeLabel(AdjustmentType t) => switch (t) {
  AdjustmentType.add => 'Add stock',
  AdjustmentType.remove => 'Remove stock',
  AdjustmentType.set => 'Set counted quantity',
};
