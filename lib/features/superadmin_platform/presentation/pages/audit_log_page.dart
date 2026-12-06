import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/platform_admin.dart';
import '../bloc/list_cubits.dart';
import '../bloc/paged_list_cubit.dart';
import '../widgets/form_kit.dart';
import '../widgets/paged_scaffold.dart';

class AuditLogPage extends StatefulWidget {
  const AuditLogPage({super.key});

  @override
  State<AuditLogPage> createState() => _AuditLogPageState();
}

class _AuditLogPageState extends State<AuditLogPage> {
  late final AuditLogCubit _cubit = sl<AuditLogCubit>();
  List<CodeLabel> _actions = const [];

  @override
  void initState() {
    super.initState();
    _cubit.actions().then((r) {
      r.fold((_) {}, (list) {
        if (mounted) setState(() => _actions = list);
      });
    });
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _pickActions() async {
    final current = (_cubit.state.filters['action'] ?? '')
        .split(',')
        .where((e) => e.isNotEmpty)
        .toSet();
    final picked = await showFormSheet<Set<String>>(
      context,
      (_) => _ActionFilterSheet(actions: _actions, selected: current),
    );
    if (picked != null) await _cubit.setFilter('action', picked.join(','));
  }

  @override
  Widget build(BuildContext context) => PagedScaffold<AuditEntry>(
    title: 'Audit log',
    cubit: _cubit,
    emptyTitle: 'No activity yet',
    emptyMessage: 'Platform actions will be listed here.',
    emptyIcon: LucideIcons.scrollText,
    actions: [
      BlocFilterBadge(
        cubit: _cubit,
        child: IconButton(
          tooltip: 'Filter by action',
          icon: const Icon(LucideIcons.listFilter),
          onPressed: _pickActions,
        ),
      ),
    ],
    itemBuilder: (context, e) => AdminCard(
      onTap: () =>
          showFormSheet<void>(context, (_) => _AuditDetailSheet(entry: e)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: StatusPill(e.actionDisplay, icon: LucideIcons.activity),
              ),
              Text(
                formatDateTime(e.createdAt),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            e.summary,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontSize: 14.5),
          ),
          const SizedBox(height: 4),
          Text(
            [
              e.actorEmail,
              if (e.businessName != null) e.businessName!,
            ].join(' · '),
            style: const TextStyle(fontSize: 12.5),
          ),
        ],
      ),
    ),
  );
}

/// Small dot on the filter icon when a filter is active.
class BlocFilterBadge extends StatelessWidget {
  const BlocFilterBadge({super.key, required this.cubit, required this.child});
  final PagedListCubit<dynamic> cubit;
  final Widget child;

  @override
  Widget build(BuildContext context) => StreamBuilder<PagedState<dynamic>>(
    stream: cubit.stream,
    initialData: cubit.state,
    builder: (context, snap) {
      final active = snap.data?.filters.isNotEmpty ?? false;
      return Badge(isLabelVisible: active, smallSize: 9, child: child);
    },
  );
}

class _ActionFilterSheet extends StatefulWidget {
  const _ActionFilterSheet({required this.actions, required this.selected});
  final List<CodeLabel> actions;
  final Set<String> selected;

  @override
  State<_ActionFilterSheet> createState() => _ActionFilterSheetState();
}

class _ActionFilterSheetState extends State<_ActionFilterSheet> {
  late final Set<String> _sel = {...widget.selected};

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Filter by action',
    submitLabel: _sel.isEmpty ? 'Show all' : 'Apply (${_sel.length})',
    onSubmit: () => Navigator.pop(context, _sel),
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final a in widget.actions)
            FilterChip(
              label: Text(a.label),
              selected: _sel.contains(a.code),
              onSelected: (s) =>
                  setState(() => s ? _sel.add(a.code) : _sel.remove(a.code)),
            ),
        ],
      ),
      if (widget.actions.isEmpty) const Text('Loading actions…'),
    ],
  );
}

class _AuditDetailSheet extends StatelessWidget {
  const _AuditDetailSheet({required this.entry});
  final AuditEntry entry;

  @override
  Widget build(BuildContext context) => FormSheet(
    title: entry.actionDisplay,
    submitLabel: 'Close',
    onSubmit: () => Navigator.pop(context),
    children: [
      Text(entry.summary, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.md),
      _row('By', entry.actorEmail),
      if (entry.businessName != null) _row('Business', entry.businessName!),
      if (entry.targetType != null) _row('Target', entry.targetType!),
      _row('When', formatDateTime(entry.createdAt)),
      if (entry.details.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          'Details',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontSize: 14),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final d in entry.details.entries) _row(d.key, '${d.value}'),
      ],
    ],
  );

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(k, style: const TextStyle(color: AppColors.muted)),
        ),
        Expanded(child: Text(v)),
      ],
    ),
  );
}
