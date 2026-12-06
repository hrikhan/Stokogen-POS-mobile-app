import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../branch/domain/branch.dart';
import '../../domain/entities/inventory_entities.dart';
import '../../domain/entities/inventory_inputs.dart';
import '../../domain/usecases/inventory_usecases.dart';
import '../bloc/lookup_cubit.dart';
import 'inv_widgets.dart';
import 'inventory_format.dart';
import 'submit_scope.dart';

const _decimal = TextInputType.numberWithOptions(decimal: true);

/// A [NeuTextField] limited to decimal input.
class _DecimalField extends StatelessWidget {
  const _DecimalField({
    required this.controller,
    required this.label,
    this.error,
    this.hint,
  });
  final TextEditingController controller;
  final String label;
  final String? error;
  final String? hint;

  @override
  Widget build(BuildContext context) => NeuTextField(
    controller: controller,
    label: label,
    hint: hint,
    keyboardType: _decimal,
    errorText: error,
  );
}

// ---------------------------------------------------------------- Unit
class UnitForm extends StatefulWidget {
  const UnitForm({super.key, this.unit});
  final IngredientUnit? unit;
  @override
  State<UnitForm> createState() => _UnitFormState();
}

class _UnitFormState extends State<UnitForm> {
  late final _name = TextEditingController(text: widget.unit?.name);
  late final _short = TextEditingController(text: widget.unit?.shortName);
  String? _nameErr, _shortErr;

  @override
  void dispose() {
    _name.dispose();
    _short.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SubmitScope(
    builder: (context, busy, submit) => FormSheet(
      title: widget.unit == null ? 'New unit' : 'Edit unit',
      children: [
        NeuTextField(
          controller: _name,
          label: 'Name',
          hint: 'Kilogram',
          errorText: _nameErr,
        ),
        NeuTextField(
          controller: _short,
          label: 'Short name',
          hint: 'kg',
          errorText: _shortErr,
        ),
        NeuButton(
          label: 'Save',
          icon: LucideIcons.check,
          loading: busy,
          onPressed: () {
            setState(() {
              _nameErr = _name.text.trim().isEmpty ? 'Enter a name' : null;
              _shortErr = _short.text.trim().isEmpty
                  ? 'Enter a short name'
                  : null;
            });
            if (_nameErr != null || _shortErr != null) return;
            submit(
              () => sl<SaveUnit>()(
                UnitInput(
                  name: _name.text.trim(),
                  shortName: _short.text.trim(),
                ),
                id: widget.unit?.id,
              ),
            );
          },
        ),
      ],
    ),
  );
}

// ------------------------------------------------------------ Category
class CategoryForm extends StatefulWidget {
  const CategoryForm({super.key, this.category});
  final IngredientCategory? category;
  @override
  State<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name);
  late final _desc = TextEditingController(text: widget.category?.description);
  String? _nameErr;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SubmitScope(
    builder: (context, busy, submit) => FormSheet(
      title: widget.category == null ? 'New category' : 'Edit category',
      children: [
        NeuTextField(
          controller: _name,
          label: 'Name',
          hint: 'Meat',
          errorText: _nameErr,
        ),
        NeuTextField(controller: _desc, label: 'Description (optional)'),
        NeuButton(
          label: 'Save',
          icon: LucideIcons.check,
          loading: busy,
          onPressed: () {
            setState(
              () =>
                  _nameErr = _name.text.trim().isEmpty ? 'Enter a name' : null,
            );
            if (_nameErr != null) return;
            submit(
              () => sl<SaveCategory>()(
                CategoryInput(
                  name: _name.text.trim(),
                  description: _desc.text.trim(),
                ),
                id: widget.category?.id,
              ),
            );
          },
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------- Ingredient
class IngredientForm extends StatefulWidget {
  const IngredientForm({super.key, required this.lookup, this.ingredient});
  final LookupState lookup;
  final Ingredient? ingredient;
  @override
  State<IngredientForm> createState() => _IngredientFormState();
}

class _IngredientFormState extends State<IngredientForm> {
  late final _name = TextEditingController(text: widget.ingredient?.name);
  late final _sku = TextEditingController(text: widget.ingredient?.sku);
  late final _cost = TextEditingController(
    text: widget.ingredient?.costPerUnit,
  );
  late final _reorder = TextEditingController(
    text: widget.ingredient == null
        ? null
        : fmtQty(widget.ingredient!.reorderLevel),
  );
  late String? _categoryId = widget.ingredient?.categoryId;
  late String? _unitId = widget.ingredient?.unitId;
  late bool _perishable = widget.ingredient?.isPerishable ?? false;
  final _err = <String, String>{};

  @override
  void dispose() {
    for (final c in [_name, _sku, _cost, _reorder]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    _err.clear();
    if (_name.text.trim().isEmpty) {
      _err['name'] = 'Enter a name';
    }
    if (_sku.text.trim().isEmpty) {
      _err['sku'] = 'Enter a SKU';
    }
    if (_categoryId == null) {
      _err['category'] = 'Choose a category';
    }
    if (_unitId == null) {
      _err['unit'] = 'Choose a unit';
    }
    if (_cost.text.isNotEmpty && !isValidDecimal(_cost.text, allowZero: true)) {
      _err['cost'] = 'Enter a valid amount';
    }
    if (_reorder.text.isNotEmpty &&
        !isValidDecimal(_reorder.text, allowZero: true)) {
      _err['reorder'] = 'Enter a valid quantity';
    }
    setState(() {});
    return _err.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lookup;
    return SubmitScope(
      builder: (context, busy, submit) => FormSheet(
        title: widget.ingredient == null ? 'New ingredient' : 'Edit ingredient',
        children: [
          NeuTextField(
            controller: _name,
            label: 'Name',
            hint: 'Beef mince',
            errorText: _err['name'],
          ),
          NeuTextField(
            controller: _sku,
            label: 'SKU',
            hint: 'ING-BEEF',
            errorText: _err['sku'],
          ),
          NeuDropdown<String>(
            label: 'Category',
            items: [for (final c in l.categories) c.id],
            value: _categoryId,
            labelOf: (id) => l.categories.firstWhere((c) => c.id == id).name,
            errorText: _err['category'],
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          NeuDropdown<String>(
            label: 'Unit',
            items: [for (final u in l.units) u.id],
            value: _unitId,
            labelOf: (id) {
              final u = l.units.firstWhere((u) => u.id == id);
              return '${u.name} (${u.shortName})';
            },
            errorText: _err['unit'],
            onChanged: (v) => setState(() => _unitId = v),
          ),
          _DecimalField(
            controller: _cost,
            label: 'Cost per unit',
            hint: '0.00',
            error: _err['cost'],
          ),
          _DecimalField(
            controller: _reorder,
            label: 'Reorder level (low-stock alert)',
            hint: '0',
            error: _err['reorder'],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Perishable'),
            value: _perishable,
            onChanged: (v) => setState(() => _perishable = v),
          ),
          NeuButton(
            label: 'Save',
            icon: LucideIcons.check,
            loading: busy,
            onPressed: () {
              if (!_validate()) return;
              submit(
                () => sl<SaveIngredient>()(
                  IngredientInput(
                    name: _name.text.trim(),
                    sku: _sku.text.trim(),
                    categoryId: _categoryId!,
                    unitId: _unitId!,
                    costPerUnit: _cost.text.trim().isEmpty
                        ? '0'
                        : _cost.text.trim(),
                    reorderLevel: _reorder.text.trim().isEmpty
                        ? '0'
                        : _reorder.text.trim(),
                    isPerishable: _perishable,
                  ),
                  id: widget.ingredient?.id,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------- Adjustment
class AdjustmentForm extends StatefulWidget {
  const AdjustmentForm({
    super.key,
    required this.lookup,
    required this.branchId,
    this.preset,
  });
  final LookupState lookup;
  final String branchId;
  final StockItem? preset;
  @override
  State<AdjustmentForm> createState() => _AdjustmentFormState();
}

class _AdjustmentFormState extends State<AdjustmentForm> {
  late String? _warehouseId = widget.preset?.warehouseId;
  late String? _ingredientId = widget.preset?.ingredientId;
  AdjustmentType _type = AdjustmentType.add;
  AdjustmentReason _reason = AdjustmentReason.countCorrection;
  final _qty = TextEditingController();
  final _cost = TextEditingController();
  final _note = TextEditingController();
  final _err = <String, String>{};

  @override
  void dispose() {
    for (final c in [_qty, _cost, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    _err.clear();
    if (_warehouseId == null) {
      _err['wh'] = 'Choose a warehouse';
    }
    if (_ingredientId == null) {
      _err['ing'] = 'Choose an ingredient';
    }
    if (!isValidDecimal(_qty.text, allowZero: _type == AdjustmentType.set)) {
      _err['qty'] = _type == AdjustmentType.set
          ? 'Enter the counted quantity'
          : 'Enter a quantity above 0';
    }
    if (_cost.text.isNotEmpty && !isValidDecimal(_cost.text, allowZero: true)) {
      _err['cost'] = 'Enter a valid amount';
    }
    setState(() {});
    return _err.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lookup;
    return SubmitScope(
      builder: (context, busy, submit) => FormSheet(
        title: 'Adjust stock',
        children: [
          _WarehouseDropdown(
            lookup: l,
            value: _warehouseId,
            error: _err['wh'],
            onChanged: (v) => setState(() => _warehouseId = v),
          ),
          _IngredientDropdown(
            lookup: l,
            value: _ingredientId,
            error: _err['ing'],
            onChanged: (v) => setState(() => _ingredientId = v),
          ),
          SegmentedButton<AdjustmentType>(
            segments: const [
              ButtonSegment(
                value: AdjustmentType.add,
                label: Text('Add'),
                icon: Icon(LucideIcons.plus, size: 16),
              ),
              ButtonSegment(
                value: AdjustmentType.remove,
                label: Text('Remove'),
                icon: Icon(LucideIcons.minus, size: 16),
              ),
              ButtonSegment(
                value: AdjustmentType.set,
                label: Text('Set'),
                icon: Icon(LucideIcons.equal, size: 16),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          _DecimalField(
            controller: _qty,
            label: _type == AdjustmentType.set
                ? 'Counted quantity'
                : 'Quantity',
            hint: '0.000',
            error: _err['qty'],
          ),
          NeuDropdown<AdjustmentReason>(
            label: 'Reason',
            items: AdjustmentReason.values,
            value: _reason,
            labelOf: reasonLabel,
            onChanged: (v) => setState(() => _reason = v ?? _reason),
          ),
          if (_type == AdjustmentType.add)
            _DecimalField(
              controller: _cost,
              label: 'Unit cost (optional)',
              hint: 'Defaults to average cost',
              error: _err['cost'],
            ),
          NeuTextField(controller: _note, label: 'Note (optional)'),
          NeuButton(
            label: 'Save adjustment',
            icon: LucideIcons.check,
            loading: busy,
            onPressed: () {
              if (!_validate()) return;
              submit(
                () => sl<CreateAdjustment>()(
                  AdjustmentInput(
                    branchId: widget.branchId,
                    warehouseId: _warehouseId!,
                    ingredientId: _ingredientId!,
                    type: _type,
                    quantity: _qty.text.trim(),
                    reason: _reason,
                    unitCost: _type == AdjustmentType.add
                        ? _cost.text.trim()
                        : null,
                    note: _note.text.trim(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------- Wastage / consumption form
enum UsageKind { wastage, consumption }

class UsageForm extends StatefulWidget {
  const UsageForm({
    super.key,
    required this.kind,
    required this.lookup,
    required this.branchId,
    this.preset,
  });
  final UsageKind kind;
  final LookupState lookup;
  final String branchId;
  final StockItem? preset;
  @override
  State<UsageForm> createState() => _UsageFormState();
}

class _UsageFormState extends State<UsageForm> {
  late String? _warehouseId = widget.preset?.warehouseId;
  late String? _ingredientId = widget.preset?.ingredientId;
  final _qty = TextEditingController();
  final _reason = TextEditingController();
  final _note = TextEditingController();
  final _err = <String, String>{};

  bool get _isWaste => widget.kind == UsageKind.wastage;

  @override
  void dispose() {
    for (final c in [_qty, _reason, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    _err.clear();
    if (_warehouseId == null) {
      _err['wh'] = 'Choose a warehouse';
    }
    if (_ingredientId == null) {
      _err['ing'] = 'Choose an ingredient';
    }
    if (!isValidDecimal(_qty.text)) {
      _err['qty'] = 'Enter a quantity above 0';
    }
    if (_isWaste && _reason.text.trim().isEmpty) {
      _err['reason'] = 'Enter a reason (e.g. Spoiled)';
    }
    setState(() {});
    return _err.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lookup;
    return SubmitScope(
      builder: (context, busy, submit) => FormSheet(
        title: _isWaste ? 'Record wastage' : 'Record usage',
        children: [
          _WarehouseDropdown(
            lookup: l,
            value: _warehouseId,
            error: _err['wh'],
            onChanged: (v) => setState(() => _warehouseId = v),
          ),
          _IngredientDropdown(
            lookup: l,
            value: _ingredientId,
            error: _err['ing'],
            onChanged: (v) => setState(() => _ingredientId = v),
          ),
          _DecimalField(
            controller: _qty,
            label: 'Quantity',
            hint: '0.000',
            error: _err['qty'],
          ),
          if (_isWaste)
            NeuTextField(
              controller: _reason,
              label: 'Reason',
              hint: 'Spoiled',
              errorText: _err['reason'],
            ),
          NeuTextField(
            controller: _note,
            label: _isWaste ? 'Note (optional)' : 'Note (e.g. staff meal)',
          ),
          NeuButton(
            label: 'Save',
            icon: LucideIcons.check,
            loading: busy,
            onPressed: () {
              if (!_validate()) return;
              final input = UsageInput(
                branchId: widget.branchId,
                warehouseId: _warehouseId!,
                ingredientId: _ingredientId!,
                quantity: _qty.text.trim(),
                reason: _reason.text.trim(),
                note: _note.text.trim(),
              );
              submit(
                () => _isWaste
                    ? sl<CreateWastage>()(input)
                    : sl<CreateConsumption>()(input),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- Warehouse
class WarehouseForm extends StatefulWidget {
  const WarehouseForm({
    super.key,
    required this.branches,
    this.warehouse,
    this.defaultBranchId,
  });
  final List<Branch> branches;
  final Warehouse? warehouse;
  final String? defaultBranchId;
  @override
  State<WarehouseForm> createState() => _WarehouseFormState();
}

class _WarehouseFormState extends State<WarehouseForm> {
  late final _name = TextEditingController(text: widget.warehouse?.name);
  late final _address = TextEditingController(text: widget.warehouse?.address);
  late final _phone = TextEditingController(text: widget.warehouse?.phone);
  late String? _branchId = widget.warehouse?.branchId ?? widget.defaultBranchId;
  late bool _default = widget.warehouse?.isDefaultSale ?? false;
  late bool _active = (widget.warehouse?.status ?? 'active') == 'active';
  final _err = <String, String>{};

  @override
  void dispose() {
    for (final c in [_name, _address, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SubmitScope(
    builder: (context, busy, submit) => FormSheet(
      title: widget.warehouse == null ? 'New warehouse' : 'Edit warehouse',
      children: [
        NeuTextField(
          controller: _name,
          label: 'Name',
          hint: 'Main store',
          errorText: _err['name'],
        ),
        NeuDropdown<String>(
          label: 'Branch',
          items: [for (final b in widget.branches) b.id],
          value: _branchId,
          labelOf: (id) => widget.branches.firstWhere((b) => b.id == id).name,
          errorText: _err['branch'],
          onChanged: widget.warehouse == null
              ? (v) => setState(() => _branchId = v)
              : null,
        ),
        NeuTextField(controller: _address, label: 'Address (optional)'),
        NeuTextField(
          controller: _phone,
          label: 'Phone (optional)',
          keyboardType: TextInputType.phone,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Default sale warehouse'),
          subtitle: const Text(
            'Orders deduct stock from here. One per branch.',
          ),
          value: _default,
          onChanged: (v) => setState(() => _default = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Active'),
          value: _active,
          onChanged: (v) => setState(() => _active = v),
        ),
        NeuButton(
          label: 'Save',
          icon: LucideIcons.check,
          loading: busy,
          onPressed: () {
            setState(() {
              _err
                ..clear()
                ..addAll({
                  if (_name.text.trim().isEmpty) 'name': 'Enter a name',
                  if (_branchId == null) 'branch': 'Choose a branch',
                });
            });
            if (_err.isNotEmpty) return;
            submit(
              () => sl<SaveWarehouse>()(
                WarehouseInput(
                  name: _name.text.trim(),
                  branchId: _branchId!,
                  address: _address.text.trim(),
                  phone: _phone.text.trim(),
                  isDefaultSale: _default,
                  active: _active,
                ),
                id: widget.warehouse?.id,
              ),
            );
          },
        ),
      ],
    ),
  );
}

// ------------------------------------------------------------- pickers
class _WarehouseDropdown extends StatelessWidget {
  const _WarehouseDropdown({
    required this.lookup,
    required this.value,
    required this.onChanged,
    this.error,
    this.label = 'Warehouse',
  });
  final LookupState lookup;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? error;
  final String label;

  @override
  Widget build(BuildContext context) => NeuDropdown<String>(
    label: label,
    items: [
      for (final w in lookup.warehouses.where((w) => w.status == 'active'))
        w.id,
    ],
    value: value,
    labelOf: (id) => lookup.warehouse(id)?.name ?? '—',
    errorText: error,
    onChanged: onChanged,
  );
}

class _IngredientDropdown extends StatelessWidget {
  const _IngredientDropdown({
    required this.lookup,
    required this.value,
    required this.onChanged,
    this.error,
  });
  final LookupState lookup;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) => NeuDropdown<String>(
    label: 'Ingredient',
    items: [
      for (final i in lookup.ingredients.where((i) => i.status == 'active'))
        i.id,
    ],
    value: value,
    labelOf: (id) {
      final i = lookup.ingredient(id);
      return i == null ? '—' : '${i.name} (${i.unitShort})';
    },
    errorText: error,
    onChanged: onChanged,
  );
}

/// Public wrappers for the transfer page.
class WarehousePicker extends StatelessWidget {
  const WarehousePicker({
    super.key,
    required this.label,
    required this.lookup,
    required this.value,
    required this.onChanged,
    this.error,
    this.branchId,
  });
  final String label;
  final LookupState lookup;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? error;
  final String? branchId;

  @override
  Widget build(BuildContext context) {
    final filtered = branchId == null
        ? lookup
        : LookupState(
            status: lookup.status,
            warehouses: lookup.warehouses
                .where((w) => w.branchId == branchId)
                .toList(),
          );
    return _WarehouseDropdown(
      lookup: filtered,
      value: value,
      label: label,
      error: error,
      onChanged: onChanged,
    );
  }
}

class IngredientPicker extends StatelessWidget {
  const IngredientPicker({
    super.key,
    required this.lookup,
    required this.value,
    required this.onChanged,
    this.error,
  });
  final LookupState lookup;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) => _IngredientDropdown(
    lookup: lookup,
    value: value,
    error: error,
    onChanged: onChanged,
  );
}

/// Shared helper for the decimal text field.
Widget decimalField(
  TextEditingController c,
  String label, {
  String? error,
  String? hint,
}) => _DecimalField(controller: c, label: label, error: error, hint: hint);
