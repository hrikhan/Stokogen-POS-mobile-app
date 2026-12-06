import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../menu/domain/menu_entities.dart';
import '../../../orders/domain/money.dart';
import '../../../orders/domain/order_entities.dart';
import '../../../tables/domain/table_entities.dart';
import '../../domain/cart.dart';
import '../cart_cubit.dart';
import '../picker_cubits.dart';

// ------------------------------------------------------------------ tables

Future<List<CartTable>?> showTablePicker(
  BuildContext context, {
  required String branchId,
  required List<CartTable> current,
}) => showModalBottomSheet<List<CartTable>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  builder: (_) => BlocProvider(
    create: (_) => sl<TablePickerCubit>(
      param1: branchId,
      param2: current.map((t) => t.id).toSet(),
    )..load(),
    child: const _TableSheet(),
  ),
);

class _TableSheet extends StatelessWidget {
  const _TableSheet();

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.7,
    maxChildSize: 0.92,
    builder: (context, scroll) => BlocBuilder<TablePickerCubit, TablePickerState>(
      builder: (context, s) {
        final cubit = context.read<TablePickerCubit>();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Choose tables',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const StatusPill('Available only', tone: PillTone.success),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: switch (s.status) {
                PickerStatus.loading => const SkeletonList(
                  count: 4,
                  itemHeight: 70,
                ),
                PickerStatus.error => ErrorState(
                  message: s.error ?? '',
                  onRetry: cubit.load,
                ),
                PickerStatus.ready =>
                  s.tables.isEmpty
                      ? const EmptyState(
                          icon: LucideIcons.armchair,
                          title: 'No tables in this branch',
                        )
                      : GridView.builder(
                          controller: scroll,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: AppSpacing.md,
                                crossAxisSpacing: AppSpacing.md,
                                childAspectRatio: 1.05,
                              ),
                          itemCount: s.tables.length,
                          itemBuilder: (_, i) => _TableTile(
                            table: s.tables[i],
                            selected: s.selected.contains(s.tables[i].id),
                            selectable: cubit.isSelectable(s.tables[i]),
                            onTap: () => cubit.toggle(s.tables[i]),
                          ),
                        ),
              },
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: NeuButton(
                  label: s.selected.isEmpty
                      ? 'Select a table'
                      : 'Confirm ${s.selected.length} table${s.selected.length == 1 ? '' : 's'}',
                  icon: LucideIcons.check,
                  onPressed: s.selected.isEmpty
                      ? null
                      : () => Navigator.pop(context, [
                          for (final t in s.tables)
                            if (s.selected.contains(t.id))
                              CartTable(id: t.id, number: t.number),
                        ]),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _TableTile extends StatelessWidget {
  const _TableTile({
    required this.table,
    required this.selected,
    required this.selectable,
    required this.onTap,
  });
  final DiningTable table;
  final bool selected;
  final bool selectable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = switch (table.status) {
      TableStatus.available => PillTone.success,
      TableStatus.occupied => PillTone.danger,
      TableStatus.reserved => PillTone.info,
    };
    return Opacity(
      opacity: selectable ? 1 : 0.5,
      child: InkWell(
        onTap: selectable ? onTap : null,
        borderRadius: AppRadius.lgAll,
        child: NeuContainer(
          depth: selected ? NeuDepth.inset : NeuDepth.raisedSm,
          borderColor: selected ? AppColors.brand : null,
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                table.number,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              Text(
                '${table.capacity} seats',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              StatusPill(table.status.label, tone: tone),
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- customers

Future<OrderCustomer?> showCustomerPicker(
  BuildContext context, {
  required String branchId,
}) => showModalBottomSheet<OrderCustomer>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  builder: (_) => BlocProvider(
    create: (_) => sl<CustomerPickerCubit>(param1: branchId)..load(),
    child: const _CustomerSheet(),
  ),
);

class _CustomerSheet extends StatefulWidget {
  const _CustomerSheet();

  @override
  State<_CustomerSheet> createState() => _CustomerSheetState();
}

class _CustomerSheetState extends State<_CustomerSheet> {
  bool _creating = false;
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) =>
            BlocBuilder<CustomerPickerCubit, CustomerPickerState>(
              builder: (context, s) {
                final cubit = context.read<CustomerPickerCubit>();
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _creating ? 'New customer' : 'Customer',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => _creating = !_creating),
                            icon: Icon(
                              _creating
                                  ? LucideIcons.search
                                  : LucideIcons.userPlus,
                              size: 18,
                            ),
                            label: Text(_creating ? 'Search' : 'New'),
                          ),
                        ],
                      ),
                    ),
                    if (_creating)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          children: [
                            NeuTextField(
                              controller: _name,
                              label: 'Full name',
                              prefixIcon: LucideIcons.user,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            NeuTextField(
                              controller: _phone,
                              label: 'Phone (optional)',
                              prefixIcon: LucideIcons.phone,
                              keyboardType: TextInputType.phone,
                            ),
                            if (s.error != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.sm,
                                ),
                                child: Text(
                                  s.error!,
                                  style: const TextStyle(
                                    color: AppColors.dangerDark,
                                  ),
                                ),
                              ),
                            const SizedBox(height: AppSpacing.lg),
                            NeuButton(
                              label: 'Save and use',
                              icon: LucideIcons.check,
                              loading: s.creating,
                              onPressed: () async {
                                final c = await cubit.create(
                                  name: _name.text,
                                  phone: _phone.text,
                                );
                                if (c != null && context.mounted) {
                                  Navigator.pop(context, toOrderCustomer(c));
                                }
                              },
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: NeuTextField(
                          hint: 'Search name or phone',
                          prefixIcon: LucideIcons.search,
                          onChanged: cubit.onQuery,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Expanded(
                        child: switch (s.status) {
                          PickerStatus.loading => const SkeletonList(
                            count: 4,
                            itemHeight: 64,
                          ),
                          PickerStatus.error => ErrorState(
                            message: s.error ?? '',
                            onRetry: cubit.load,
                          ),
                          PickerStatus.ready =>
                            s.results.isEmpty
                                ? EmptyState(
                                    icon: LucideIcons.users,
                                    title: 'No customers found',
                                    message: 'Tap “New” to add one.',
                                    action: null,
                                  )
                                : ListView.separated(
                                    controller: scroll,
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    itemCount: s.results.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: AppSpacing.sm),
                                    itemBuilder: (_, i) {
                                      final c = s.results[i];
                                      return InkWell(
                                        borderRadius: AppRadius.mdAll,
                                        onTap: () => Navigator.pop(
                                          context,
                                          toOrderCustomer(c),
                                        ),
                                        child: NeuContainer(
                                          depth: NeuDepth.raisedSm,
                                          radius: AppRadius.md,
                                          padding: const EdgeInsets.all(
                                            AppSpacing.md,
                                          ),
                                          child: Row(
                                            children: [
                                              CircleAvatar(
                                                backgroundColor:
                                                    AppColors.brandSoft,
                                                child: Text(
                                                  c.initials,
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.brandStrong,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.md,
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      c.fullName,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    if (c.phone.isNotEmpty)
                                                      Text(
                                                        c.phone,
                                                        style: const TextStyle(
                                                          color:
                                                              AppColors.muted,
                                                          fontSize: 12.5,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              StatusPill(
                                                '${c.loyaltyPoints} pts',
                                                tone: PillTone.info,
                                                icon: LucideIcons.star,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                        },
                      ),
                    ],
                  ],
                );
              },
            ),
      ),
    );
  }
}

// ------------------------------------------------------------------ offers

/// Pops the chosen [Offer], or a sentinel via [OfferChoice].
class OfferChoice {
  const OfferChoice(this.offer);
  final Offer? offer; // null = remove offer
}

Future<OfferChoice?> showOfferPicker(
  BuildContext context, {
  required List<Offer> offers,
  required Money subtotal,
  required String currency,
  Offer? selected,
}) => showModalBottomSheet<OfferChoice>(
  context: context,
  showDragHandle: true,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  builder: (context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      children: [
        Text('Offers', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        if (offers.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Text('No offers are running right now.'),
          ),
        for (final o in offers) ...[
          Builder(
            builder: (context) {
              final min = Money.parse(o.minOrderAmount);
              final applicable =
                  !(min.isPositive && subtotal.cents < min.cents);
              return Opacity(
                opacity: applicable ? 1 : 0.5,
                child: InkWell(
                  onTap: applicable
                      ? () => Navigator.pop(context, OfferChoice(o))
                      : null,
                  borderRadius: AppRadius.mdAll,
                  child: NeuContainer(
                    depth: selected?.id == o.id
                        ? NeuDepth.inset
                        : NeuDepth.raisedSm,
                    radius: AppRadius.md,
                    borderColor: selected?.id == o.id ? AppColors.brand : null,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.tag, color: AppColors.brand),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${o.type == OfferType.percent ? '${o.discountValue}% off' : '${Money.parse(o.discountValue).format(currency)} off'}'
                                '${min.isPositive ? ' · min ${min.format(currency)}' : ''}'
                                '${o.code == null ? '' : ' · ${o.code}'}',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (applicable)
                          StatusPill(
                            '-${offerDiscountText(o, subtotal, currency)}',
                            tone: PillTone.success,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (selected != null)
          TextButton.icon(
            onPressed: () => Navigator.pop(context, const OfferChoice(null)),
            icon: const Icon(LucideIcons.x, size: 18),
            label: const Text('Remove offer'),
          ),
      ],
    ),
  ),
);

String offerDiscountText(Offer o, Money subtotal, String currency) =>
    offerDiscount(o, subtotal).format(currency);
