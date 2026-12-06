import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../bloc/base_cubits.dart';
import '../bloc/purchasing_cubits.dart';
import '../purchasing_access.dart';
import '../widgets/common.dart';

/// Tab root: supplier list with search.
class SuppliersPage extends StatelessWidget {
  const SuppliersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SupplierListCubit(sl<PurchasingUseCases>())..load(),
    child: const _SuppliersView(),
  );
}

class _SuppliersView extends StatefulWidget {
  const _SuppliersView();

  @override
  State<_SuppliersView> createState() => _SuppliersViewState();
}

class _SuppliersViewState extends State<_SuppliersView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final access = PurchasingAccess.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Suppliers')),
      floatingActionButton: access.canWrite
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Supplier'),
              onPressed: () async {
                final saved = await context.push<bool>(
                  '/purchasing/suppliers/new',
                );
                if (saved == true && context.mounted) {
                  context.read<SupplierListCubit>().load();
                }
              },
            )
          : null,
      body: PagedBody<SupplierListCubit, Supplier>(
        emptyTitle: 'No suppliers yet',
        emptyMessage: 'Add your first supplier to start purchasing.',
        emptyIcon: LucideIcons.truck,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: NeuTextField(
            controller: _search,
            hint: 'Search suppliers',
            prefixIcon: LucideIcons.search,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => context.read<SupplierListCubit>().setSearch(v),
          ),
        ),
        itemBuilder: (context, s) => _SupplierTile(s),
      ),
    );
  }
}

class _SupplierTile extends StatelessWidget {
  const _SupplierTile(this.s);
  final Supplier s;

  @override
  Widget build(BuildContext context) {
    final bal = double.tryParse(s.currentBalance) ?? 0;
    return InkWell(
      borderRadius: AppRadius.lgAll,
      onTap: () async {
        await context.push('/purchasing/suppliers/${s.id}');
        if (context.mounted) context.read<SupplierListCubit>().refresh();
      },
      child: NeuContainer(
        depth: NeuDepth.raisedSm,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            const Icon(LucideIcons.truck, color: AppColors.brand),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.name,
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (s.phone.isNotEmpty || s.contactPerson.isNotEmpty)
                    Text(
                      [
                        s.contactPerson,
                        s.phone,
                      ].where((e) => e.isNotEmpty).join(' · '),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!s.isActive)
                  const StatusPill('Inactive', tone: PillTone.warning),
                Text(
                  fmtMoney(context, s.currentBalance),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: bal < 0 ? AppColors.dangerDark : AppColors.ink,
                  ),
                ),
                Text(
                  bal < 0 ? 'owes you' : 'balance',
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- form

class SupplierFormPage extends StatelessWidget {
  const SupplierFormPage({super.key, this.existing});
  final Supplier? existing;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SupplierFormCubit(sl<PurchasingUseCases>()),
    child: OpListener<SupplierFormCubit, Supplier>(
      child: _SupplierForm(existing),
    ),
  );
}

class _SupplierForm extends StatefulWidget {
  const _SupplierForm(this.s);
  final Supplier? s;

  @override
  State<_SupplierForm> createState() => _SupplierFormState();
}

class _SupplierFormState extends State<_SupplierForm> {
  late final _name = TextEditingController(text: widget.s?.name);
  late final _contact = TextEditingController(text: widget.s?.contactPerson);
  late final _email = TextEditingController(text: widget.s?.email);
  late final _phone = TextEditingController(text: widget.s?.phone);
  late final _address = TextEditingController(text: widget.s?.address);
  late final _tax = TextEditingController(text: widget.s?.taxNumber);
  late final _opening = TextEditingController(
    text: widget.s?.openingBalance ?? '0.00',
  );
  late bool _active = widget.s?.isActive ?? true;
  String? _nameError;

  @override
  void dispose() {
    for (final c in [
      _name,
      _contact,
      _email,
      _phone,
      _address,
      _tax,
      _opening,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = 'Name is required');
      return;
    }
    setState(() => _nameError = null);
    context.read<SupplierFormCubit>().save(
      SupplierDraft(
        id: widget.s?.id,
        name: _name.text.trim(),
        contactPerson: _contact.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        taxNumber: _tax.text.trim(),
        openingBalance: (double.tryParse(_opening.text) ?? 0).toStringAsFixed(
          2,
        ),
        status: _active ? 'active' : 'inactive',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select((SupplierFormCubit c) => c.state.busy);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.s == null ? 'New supplier' : 'Edit supplier'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          NeuTextField(
            controller: _name,
            label: 'Name',
            hint: 'Fresh Meat Co.',
            prefixIcon: LucideIcons.truck,
            errorText: _nameError,
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _contact,
            label: 'Contact person',
            prefixIcon: LucideIcons.user,
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _phone,
            label: 'Phone',
            prefixIcon: LucideIcons.phone,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _email,
            label: 'Email',
            prefixIcon: LucideIcons.mail,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _address,
            label: 'Address',
            prefixIcon: LucideIcons.mapPin,
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _tax,
            label: 'Tax / BIN number',
            prefixIcon: LucideIcons.badgeCheck,
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _opening,
            label: 'Opening balance',
            prefixIcon: LucideIcons.wallet,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Active'),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuButton(
            label: 'Save supplier',
            icon: LucideIcons.check,
            loading: busy,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- detail

class SupplierDetailPage extends StatelessWidget {
  const SupplierDetailPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final uc = sl<PurchasingUseCases>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SupplierDetailCubit(uc, id)..load()),
        BlocProvider(create: (_) => StatementCubit(uc, id)..load()),
      ],
      child: OpListener<SupplierDetailCubit, Supplier>(
        child: _SupplierDetail(id),
      ),
    );
  }
}

class _SupplierDetail extends StatelessWidget {
  const _SupplierDetail(this.id);
  final String id;

  @override
  Widget build(BuildContext context) {
    final access = PurchasingAccess.of(context);
    final supplier = context.select((SupplierDetailCubit c) => c.state.data);
    return Scaffold(
      appBar: AppBar(
        title: Text(supplier?.name ?? 'Supplier'),
        actions: [
          if (supplier != null && access.canWrite) ...[
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(LucideIcons.pencil),
              onPressed: () async {
                final saved = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => SupplierFormPage(existing: supplier),
                  ),
                );
                if (saved == true && context.mounted) {
                  context.read<SupplierDetailCubit>().load();
                  context.read<StatementCubit>().load();
                }
              },
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(LucideIcons.trash2, color: AppColors.danger),
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Delete supplier?',
                  message: 'This cannot be undone.',
                  action: 'Delete',
                  danger: true,
                );
                if (ok && context.mounted) {
                  context.read<SupplierDetailCubit>().delete();
                }
              },
            ),
          ],
        ],
      ),
      body: LoadBody<SupplierDetailCubit, Supplier>(
        builder: (context, s) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SectionCard(
              title: 'Details',
              trailing: StatusPill(
                s.isActive ? 'Active' : 'Inactive',
                tone: s.isActive ? PillTone.success : PillTone.warning,
              ),
              child: Column(
                children: [
                  if (s.contactPerson.isNotEmpty)
                    InfoRow('Contact', s.contactPerson),
                  if (s.phone.isNotEmpty) InfoRow('Phone', s.phone),
                  if (s.email.isNotEmpty) InfoRow('Email', s.email),
                  if (s.address.isNotEmpty) InfoRow('Address', s.address),
                  if (s.taxNumber.isNotEmpty) InfoRow('Tax no.', s.taxNumber),
                  InfoRow(
                    'Opening balance',
                    fmtMoney(context, s.openingBalance),
                  ),
                  InfoRow(
                    'Current balance',
                    fmtMoney(context, s.currentBalance),
                    bold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: NeuButton(
                    label: 'Orders',
                    icon: LucideIcons.fileText,
                    style: NeuButtonStyle.secondary,
                    onPressed: () =>
                        context.push('/purchasing/orders?supplier_id=${s.id}'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: NeuButton(
                    label: 'Payments',
                    icon: LucideIcons.banknote,
                    style: NeuButtonStyle.secondary,
                    onPressed: () => context.push(
                      '/purchasing/payments?supplier_id=${s.id}',
                    ),
                  ),
                ),
              ],
            ),
            if (access.canWrite) ...[
              const SizedBox(height: AppSpacing.md),
              NeuButton(
                label: 'Pay on account',
                icon: LucideIcons.wallet,
                onPressed: () async {
                  final done = await context.push<bool>(
                    '/purchasing/payments/new?supplier_id=${s.id}',
                  );
                  if (done == true && context.mounted) {
                    context.read<SupplierDetailCubit>().reload();
                    context.read<StatementCubit>().load();
                  }
                },
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            const _StatementSection(),
          ],
        ),
      ),
    );
  }
}

class _StatementSection extends StatelessWidget {
  const _StatementSection();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StatementCubit>();
    return BlocBuilder<StatementCubit, LoadState<SupplierStatement>>(
      builder: (context, s) {
        return SectionCard(
          title: 'Statement',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DateField(
                      label: 'From',
                      value: cubit.from,
                      clearable: true,
                      onChanged: (v) => cubit.setRange(v, cubit.to),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: DateField(
                      label: 'To',
                      value: cubit.to,
                      clearable: true,
                      onChanged: (v) => cubit.setRange(cubit.from, v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (s.status == LoadStatus.loading ||
                  s.data == null && s.status != LoadStatus.failure)
                const SkeletonBox(height: 120)
              else if (s.status == LoadStatus.failure)
                ErrorState(
                  message: s.error ?? 'Could not load statement.',
                  onRetry: cubit.load,
                )
              else ...[
                InfoRow('Opening', fmtMoney(context, s.data!.openingBalance)),
                InfoRow('Purchases', fmtMoney(context, s.data!.totalPurchases)),
                InfoRow('Payments', fmtMoney(context, s.data!.totalPayments)),
                InfoRow(
                  'Closing',
                  fmtMoney(context, s.data!.closingBalance),
                  bold: true,
                ),
                const Divider(height: AppSpacing.xl),
                if (s.data!.entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Text('No entries in this period.'),
                  )
                else
                  for (final e in s.data!.entries)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        e.type == 'PURCHASE'
                            ? LucideIcons.shoppingBag
                            : LucideIcons.banknote,
                        color: e.type == 'PURCHASE'
                            ? AppColors.warningDark
                            : AppColors.successDark,
                      ),
                      title: Text(e.reference.isEmpty ? e.type : e.reference),
                      subtitle: Text(e.date),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            e.type == 'PURCHASE'
                                ? '+${fmtMoney(context, e.debit)}'
                                : '-${fmtMoney(context, e.credit)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: e.type == 'PURCHASE'
                                  ? AppColors.warningDark
                                  : AppColors.successDark,
                            ),
                          ),
                          Text(
                            'Bal ${fmtMoney(context, e.balance)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ],
          ),
        );
      },
    );
  }
}
