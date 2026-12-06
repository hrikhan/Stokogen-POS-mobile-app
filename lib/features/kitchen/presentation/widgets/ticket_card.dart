import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/kitchen_entities.dart';
import 'ticket_age_badge.dart';

PillTone priorityTone(TicketPriority p) => switch (p) {
  TicketPriority.low => PillTone.neutral,
  TicketPriority.normal => PillTone.info,
  TicketPriority.high => PillTone.warning,
  TicketPriority.urgent => PillTone.danger,
};

String orderTypeLabel(String t) => switch (t) {
  'DINE_IN' => 'Dine in',
  'TAKEAWAY' => 'Takeaway',
  'DELIVERY' => 'Delivery',
  'ONLINE' => 'Online',
  _ => t,
};

IconData orderTypeIcon(String t) => switch (t) {
  'DINE_IN' => LucideIcons.utensils,
  'TAKEAWAY' => LucideIcons.shoppingBag,
  'DELIVERY' => LucideIcons.bike,
  _ => LucideIcons.globe,
};

/// One ticket on the board. Actions are callbacks; no business logic here.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.busy,
    required this.readOnly,
    required this.myStaffId,
    required this.onAction,
    required this.onItemAction,
    required this.onPriority,
    required this.onAssignToggle,
  });

  final KitchenTicket ticket;
  final bool busy;
  final bool readOnly;

  /// Current user's staff id (null for business admins / super admins).
  final String? myStaffId;
  final void Function(TicketAction) onAction;
  final void Function(KitchenItem, ItemAction) onItemAction;
  final VoidCallback onPriority;
  final VoidCallback onAssignToggle;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final canAct = !busy && !readOnly;
    final mine =
        myStaffId != null &&
        t.activeAssignments.any((a) => a.staffId == myStaffId);

    return NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // header
          Row(
            children: [
              Icon(
                orderTypeIcon(t.orderType),
                size: 20,
                color: AppColors.brand,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.orderNumber,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      t.ticketNumber,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TicketAgeBadge(since: t.receivedAt, active: t.status.isActive),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              StatusPill(orderTypeLabel(t.orderType), tone: PillTone.neutral),
              if (t.tables.isNotEmpty)
                StatusPill(
                  'Table ${t.tables.join(', ')}',
                  tone: PillTone.info,
                  icon: LucideIcons.armchair,
                ),
              if (t.guestCount != null)
                StatusPill('${t.guestCount} guests', icon: LucideIcons.users),
              if (t.waiterName != null)
                StatusPill(t.waiterName!, icon: LucideIcons.userRound),
              GestureDetector(
                onTap: canAct && t.status.isActive ? onPriority : null,
                child: StatusPill(
                  t.priority.label,
                  tone: priorityTone(t.priority),
                  icon: LucideIcons.flag,
                ),
              ),
            ],
          ),
          if (t.notes != null && t.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _Note(t.notes!),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.line),
          // items
          for (final item in t.items)
            _ItemRow(
              item: item,
              // Items can be worked once the ticket has been accepted.
              enabled:
                  canAct &&
                  t.status != TicketStatus.newTicket &&
                  t.status.isActive,
              onAction: (a) => onItemAction(item, a),
            ),
          if (t.activeAssignments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              children: [
                for (final a in t.activeAssignments)
                  StatusPill(a.staffName, icon: LucideIcons.chefHat),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _Actions(
            ticket: t,
            canAct: canAct,
            busy: busy,
            canAssign: myStaffId != null && t.status.isActive,
            assignedToMe: mine,
            onAction: onAction,
            onAssignToggle: onAssignToggle,
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.warningSoft,
      borderRadius: AppRadius.mdAll,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          LucideIcons.messageSquareText,
          size: 16,
          color: AppColors.warningDark,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.warningDark, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.enabled,
    required this.onAction,
  });
  final KitchenItem item;
  final bool enabled;
  final void Function(ItemAction) onAction;

  @override
  Widget build(BuildContext context) {
    final i = item;
    final cancelled = i.status == ItemStatus.cancelled;
    final next = switch (i.status) {
      ItemStatus.pending => (ItemAction.start, 'Start'),
      ItemStatus.preparing => (ItemAction.markReady, 'Ready'),
      ItemStatus.ready => (ItemAction.markServed, 'Serve'),
      _ => null,
    };
    final details = [...i.modifiers, ...i.addons.map((a) => '+ $a')];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${i.quantity}×',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.brandStrong,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    decoration: cancelled ? TextDecoration.lineThrough : null,
                    color: cancelled ? AppColors.muted : AppColors.ink,
                  ),
                ),
                if (details.isNotEmpty)
                  Text(
                    details.join(' · '),
                    style: const TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 12.5,
                    ),
                  ),
                if (i.note != null && i.note!.isNotEmpty)
                  Text(
                    '“${i.note}”',
                    style: const TextStyle(
                      color: AppColors.warningDark,
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                const SizedBox(height: 4),
                StatusPill(i.status.label, tone: _itemTone(i.status)),
              ],
            ),
          ),
          if (next != null)
            TextButton(
              onPressed: enabled ? () => onAction(next.$1) : null,
              style: TextButton.styleFrom(minimumSize: const Size(56, 48)),
              child: Text(
                next.$2,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          if (enabled &&
              i.status != ItemStatus.cancelled &&
              i.status != ItemStatus.served)
            PopupMenuButton<ItemAction>(
              tooltip: 'Item options',
              icon: const Icon(
                LucideIcons.ellipsisVertical,
                size: 18,
                color: AppColors.muted,
              ),
              onSelected: onAction,
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: ItemAction.cancel,
                  child: Text('Cancel item'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  PillTone _itemTone(ItemStatus s) => switch (s) {
    ItemStatus.pending => PillTone.neutral,
    ItemStatus.preparing => PillTone.warning,
    ItemStatus.ready => PillTone.success,
    ItemStatus.served => PillTone.info,
    ItemStatus.cancelled => PillTone.danger,
  };
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.ticket,
    required this.canAct,
    required this.busy,
    required this.canAssign,
    required this.assignedToMe,
    required this.onAction,
    required this.onAssignToggle,
  });

  final KitchenTicket ticket;
  final bool canAct;
  final bool busy;
  final bool canAssign;
  final bool assignedToMe;
  final void Function(TicketAction) onAction;
  final VoidCallback onAssignToggle;

  @override
  Widget build(BuildContext context) {
    final primary = switch (ticket.status) {
      TicketStatus.newTicket => (
        TicketAction.accept,
        'Accept',
        LucideIcons.check,
      ),
      TicketStatus.accepted => (
        TicketAction.start,
        'Start cooking',
        LucideIcons.flame,
      ),
      TicketStatus.inProgress => (
        TicketAction.markReady,
        'Mark ready',
        LucideIcons.bellRing,
      ),
      TicketStatus.ready => (
        TicketAction.markServed,
        'Mark served',
        LucideIcons.badgeCheck,
      ),
      _ => null,
    };
    if (primary == null) return const SizedBox.shrink();

    return Column(
      children: [
        NeuButton(
          label: primary.$2,
          icon: primary.$3,
          loading: busy,
          onPressed: canAct ? () => onAction(primary.$1) : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            if (canAssign)
              Expanded(
                child: TextButton.icon(
                  onPressed: canAct ? onAssignToggle : null,
                  icon: Icon(
                    assignedToMe ? LucideIcons.userMinus : LucideIcons.userPlus,
                    size: 18,
                  ),
                  label: Text(assignedToMe ? 'Unassign me' : 'Assign to me'),
                ),
              ),
            Expanded(
              child: TextButton.icon(
                onPressed: canAct ? () => onAction(TicketAction.cancel) : null,
                icon: const Icon(LucideIcons.circleX, size: 18),
                label: const Text('Cancel'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.dangerDark,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
