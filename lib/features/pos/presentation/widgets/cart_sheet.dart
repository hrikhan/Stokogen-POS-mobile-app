import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/cart.dart';
import '../../../menu/domain/menu_entities.dart';
import '../cart_cubit.dart';
import '../checkout_args.dart';
import 'item_sheet.dart' show QtyStepper;

/// Slide-up cart. "Checkout" pushes the checkout page with the same cart.
Future<void> showCartSheet(
  BuildContext context, {
  required CartCubit cart,
  required String currency,
  required String vat,
  List<Offer> offers = const [],
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  builder: (_) => BlocProvider.value(
    value: cart,
    child: _CartSheet(currency: currency, vat: vat, offers: offers),
  ),
);

class _CartSheet extends StatelessWidget {
  const _CartSheet({
    required this.currency,
    required this.vat,
    required this.offers,
  });
  final String currency;
  final String vat;
  final List<Offer> offers;

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.75,
    maxChildSize: 0.95,
    minChildSize: 0.4,
    builder: (context, scroll) => BlocBuilder<CartCubit, CartState>(
      builder: (context, s) {
        final cart = context.read<CartCubit>();
        final totals = s.totals(vat);
        if (s.lines.isEmpty) {
          return const EmptyState(
            icon: LucideIcons.shoppingCart,
            title: 'Your cart is empty',
            message: 'Tap items to add them.',
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.isEditing
                          ? 'Edit ${s.editing!.number}'
                          : 'Cart (${s.itemCount})',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (!s.isEditing)
                    TextButton(
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('Clear cart?'),
                            content: const Text('All items will be removed.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(c, true),
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          cart.clear();
                          nav.pop();
                        }
                      },
                      child: const Text('Clear'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: scroll,
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: s.lines.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, i) =>
                    _LineCard(line: s.lines[i], currency: currency),
              ),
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Subtotal',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          totals.subtotal.format(currency),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    NeuButton(
                      label: s.isEditing ? 'Review changes' : 'Checkout',
                      icon: LucideIcons.arrowRight,
                      onPressed: () {
                        Navigator.pop(context);
                        context.push(
                          '/pos/checkout',
                          extra: CheckoutArgs(cart: cart, offers: offers),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _LineCard extends StatelessWidget {
  const _LineCard({required this.line, required this.currency});
  final CartLine line;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartCubit>();
    final extras = [
      if (line.variantName != null) line.variantName!,
      for (final m in line.modifiers) m.name,
      for (final a in line.addons)
        a.count > 1 ? '${a.name} ×${a.count}' : a.name,
    ];
    return NeuContainer(
      depth: NeuDepth.raisedSm,
      radius: AppRadius.md,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  line.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                line.total.format(currency),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (extras.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                extras.join(' · '),
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            ),
          if (line.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '“${line.note}”',
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontSize: 12.5,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              QtyStepper(
                value: line.quantity,
                onChanged: (q) => cart.setQuantity(line.key, q),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Add note',
                icon: const Icon(LucideIcons.messageSquare, size: 20),
                onPressed: () async {
                  final ctrl = TextEditingController(text: line.note);
                  final note = await showDialog<String>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Note for the kitchen'),
                      content: TextField(
                        controller: ctrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          hintText: 'e.g. well done',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(c, ctrl.text.trim()),
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                  );
                  if (note != null) cart.setLineNote(line.key, note);
                },
              ),
              IconButton(
                tooltip: 'Remove',
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 20,
                  color: AppColors.danger,
                ),
                onPressed: () => cart.removeLine(line.key),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
