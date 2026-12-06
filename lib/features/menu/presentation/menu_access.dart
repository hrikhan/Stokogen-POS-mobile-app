import '../../auth/domain/entities/user.dart';

/// Who may change the menu (and only when the subscription is not read-only).
bool canEditMenu(User? u) =>
    u != null &&
    !u.isReadOnly &&
    (u.role == UserRole.businessAdmin || u.role == UserRole.manager);

/// `BDT 350.00` style money text from an API decimal string.
String moneyText(String? amount, String currency) {
  if (amount == null) return '-';
  final v = double.tryParse(amount) ?? 0;
  return currency.isEmpty
      ? v.toStringAsFixed(2)
      : '$currency ${v.toStringAsFixed(2)}';
}
