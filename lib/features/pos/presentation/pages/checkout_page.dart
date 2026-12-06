import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../../menu/domain/menu_entities.dart';
import '../../../orders/domain/order_entities.dart';
import '../../../orders/presentation/order_access.dart';
import '../../../orders/presentation/widgets/order_widgets.dart';
import '../cart_cubit.dart';
import '../widgets/item_sheet.dart' show QtyStepper;
import '../widgets/pickers.dart';

/// Order details before sending: type, tables, customer, offer, charges, notes.
class CheckoutPage extends StatelessWidget {
  const CheckoutPage({super.key, required this.cart, this.offers = const []});
  final CartCubit cart;

  /// Offers from the menu already loaded by the POS page.
  final List<Offer> offers;

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: cart,
    child: _View(offers: offers),
  );
}

class _View extends StatefulWidget {
  const _View({required this.offers});
  final List<Offer> offers;

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  late final CartCubit _cart = context.read<CartCubit>();
  late final _notes = TextEditingController(text: _cart.state.notes);
  late final _address = TextEditingController(
    text: _cart.state.deliveryAddress,
  );
  late final _service = TextEditingController(
    text: _cart.state.serviceChargeText,
  );
  late final _delivery = TextEditingController(
    text: _cart.state.deliveryChargeText,
  );
  late final _discount = TextEditingController(
    text: _cart.state.manualDiscountText,
  );

  @override
  void dispose() {
    for (final c in [_notes, _address, _service, _delivery, _discount]) {
      c.dispose();
    }
    super.dispose();
  }

  String _vat(CartState s) {
    final b = context.read<BranchCubit>().state;
    return b.branches
            .where((x) => x.id == s.branchId)
            .firstOrNull
            ?.vatPercent ??
        b.selected?.vatPercent ??
        '0.00';
  }

  @override
  Widget build(BuildContext context) {
    final currency = currencyOf(context);
    final canManage = canManageOrders(
      context.select((AuthBloc b) => b.state.user),
    );

    return BlocConsumer<CartCubit, CartState>(
      listenWhen: (p, c) => p.submit != c.submit,
      listener: (context, s) {
        if (s.submit == CartSubmit.failure && s.error != null) {
          showAppSnack(context, s.error!, error: true);
        }
        if (s.submit == CartSubmit.success && s.result != null) {
          final order = s.result!;
          if (s.isEditing) {
            showAppSnack(context, 'Order updated');
            // Back through checkout and the editor to the order detail.
            context.pop(true);
            if (context.canPop()) context.pop(true);
          } else {
            context.pushReplacement('/pos/placed', extra: order);
            _cart.acknowledge();
          }
        }
      },
      builder: (context, s) {
        final totals = s.totals(_vat(s));
        final submitting = s.submit == CartSubmit.submitting;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.isEditing ? 'Save changes' : 'Checkout'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              if (!canManage)
                const _Banner(
                  'Your account cannot place orders right now (read-only or no permission).',
                ),
              SectionCard(
                title: 'Order type',
                icon: LucideIcons.layoutList,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final t in OrderType.values)
                      ChoiceChip(
                        avatar: Icon(
                          typeIcon(t),
                          size: 18,
                          color: s.orderType == t
                              ? AppColors.brandStrong
                              : AppColors.muted,
                        ),
                        label: Text(t.label),
                        selected: s.orderType == t,
                        showCheckmark: false,
                        selectedColor: AppColors.brandSoft,
                        onSelected: s.isEditing
                            ? null
                            : (_) => _cart.setOrderType(t),
                      ),
                  ],
                ),
              ),
              if (s.orderType == OrderType.dineIn) ...[
                const SizedBox(height: AppSpacing.lg),
                SectionCard(
                  title: 'Table & guests',
                  icon: LucideIcons.armchair,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (s.tables.isEmpty)
                        const Text('No table selected.')
                      else
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final t in s.tables)
                              StatusPill(
                                'Table ${t.number}',
                                tone: PillTone.info,
                              ),
                          ],
                        ),
                      const SizedBox(height: AppSpacing.md),
                      NeuButton(
                        label: s.tables.isEmpty
                            ? 'Choose tables'
                            : 'Change tables',
                        icon: LucideIcons.armchair,
                        style: NeuButtonStyle.secondary,
                        onPressed: () async {
                          final t = await showTablePicker(
                            context,
                            branchId: s.branchId,
                            current: s.tables,
                          );
                          if (t != null) _cart.setTables(t);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Guests',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          QtyStepper(
                            value: s.guestCount ?? 1,
                            onChanged: _cart.setGuests,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (s.orderType == OrderType.delivery) ...[
                const SizedBox(height: AppSpacing.lg),
                SectionCard(
                  title: 'Delivery',
                  icon: LucideIcons.bike,
                  child: Column(
                    children: [
                      NeuTextField(
                        controller: _address,
                        label: 'Address',
                        hint: 'House, road, area',
                        prefixIcon: LucideIcons.mapPin,
                        onChanged: _cart.setDeliveryAddress,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      NeuTextField(
                        controller: _delivery,
                        label: 'Delivery charge',
                        hint: '0.00',
                        prefixIcon: LucideIcons.coins,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: _cart.setDeliveryCharge,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: 'Customer',
                icon: LucideIcons.user,
                child: s.customer == null
                    ? NeuButton(
                        label: 'Add customer',
                        icon: LucideIcons.userPlus,
                        style: NeuButtonStyle.secondary,
                        onPressed: () => _pickCustomer(context, s),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.customer!.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (s.customer!.phone.isNotEmpty)
                                  Text(
                                    s.customer!.phone,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          StatusPill(
                            '${s.customer!.loyaltyPoints} pts',
                            tone: PillTone.info,
                            icon: LucideIcons.star,
                          ),
                          IconButton(
                            tooltip: 'Change customer',
                            icon: const Icon(LucideIcons.pencil, size: 18),
                            onPressed: () => _pickCustomer(context, s),
                          ),
                          IconButton(
                            tooltip: 'Remove customer',
                            icon: const Icon(LucideIcons.x, size: 18),
                            onPressed: () => _cart.setCustomer(null),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: 'Discount & charges',
                icon: LucideIcons.tag,
                child: Column(
                  children: [
                    _OfferTile(
                      offer: s.offer,
                      discount: totals.discount.format(currency),
                      onTap: () => _pickOffer(context, s, currency),
                    ),
                    if (s.offer == null) ...[
                      const SizedBox(height: AppSpacing.md),
                      NeuTextField(
                        controller: _discount,
                        label: 'Manual discount',
                        hint: '0.00',
                        prefixIcon: LucideIcons.badgePercent,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: _cart.setManualDiscount,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    NeuTextField(
                      controller: _service,
                      label: 'Service charge',
                      hint: '0.00',
                      prefixIcon: LucideIcons.conciergeBell,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: _cart.setServiceCharge,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: 'Order note',
                icon: LucideIcons.messageSquare,
                child: NeuTextField(
                  controller: _notes,
                  hint: 'Anything the kitchen or cashier should know',
                  onChanged: _cart.setNotes,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: 'Summary (estimate)',
                icon: LucideIcons.receipt,
                child: Column(
                  children: [
                    SummaryRow(
                      'Subtotal (${s.itemCount} items)',
                      totals.subtotal.format(currency),
                    ),
                    if (totals.discount.isPositive)
                      SummaryRow(
                        'Discount',
                        '-${totals.discount.format(currency)}',
                        color: AppColors.successDark,
                      ),
                    if (totals.tax.isPositive)
                      SummaryRow('Tax', totals.tax.format(currency)),
                    if (totals.serviceCharge.isPositive)
                      SummaryRow(
                        'Service charge',
                        totals.serviceCharge.format(currency),
                      ),
                    if (totals.deliveryCharge.isPositive)
                      SummaryRow(
                        'Delivery charge',
                        totals.deliveryCharge.format(currency),
                      ),
                    const Divider(),
                    SummaryRow(
                      'Total',
                      totals.total.format(currency),
                      bold: true,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Final amounts are calculated by the server.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (s.submit == CartSubmit.failure && s.error != null) ...[
                const SizedBox(height: AppSpacing.md),
                _Banner(s.error!),
              ],
              const SizedBox(height: 120),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: NeuButton(
                label: s.isEditing
                    ? 'Save changes'
                    : 'Place order · ${totals.total.format(currency)}',
                icon: s.isEditing ? LucideIcons.save : LucideIcons.send,
                loading: submitting,
                onPressed: canManage ? _cart.submit : null,
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickCustomer(BuildContext context, CartState s) async {
    final c = await showCustomerPicker(context, branchId: s.branchId);
    if (c != null) _cart.setCustomer(c);
  }

  Future<void> _pickOffer(
    BuildContext context,
    CartState s,
    String currency,
  ) async {
    final choice = await showOfferPicker(
      context,
      offers: widget.offers,
      subtotal: s.totals(_vat(s)).subtotal,
      currency: currency,
      selected: s.offer,
    );
    if (choice != null) _cart.setOffer(choice.offer);
  }
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({
    required this.offer,
    required this.discount,
    required this.onTap,
  });
  final Offer? offer;
  final String discount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadius.mdAll,
    child: NeuContainer(
      depth: NeuDepth.inset,
      radius: AppRadius.md,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          const Icon(LucideIcons.tag, color: AppColors.brand),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              offer == null
                  ? 'Apply an offer'
                  : '${offer!.title}${offer!.code == null ? '' : ' (${offer!.code})'}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (offer != null) StatusPill('-$discount', tone: PillTone.success),
          const Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: AppColors.muted,
          ),
        ],
      ),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.dangerSoft,
      borderRadius: AppRadius.mdAll,
    ),
    child: Row(
      children: [
        const Icon(
          LucideIcons.circleAlert,
          size: 18,
          color: AppColors.dangerDark,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.dangerDark,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    ),
  );
}
