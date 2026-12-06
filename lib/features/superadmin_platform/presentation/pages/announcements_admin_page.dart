import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/announcement.dart';
import '../bloc/list_cubits.dart';
import '../widgets/form_kit.dart';
import '../widgets/paged_scaffold.dart';

class AnnouncementsAdminPage extends StatefulWidget {
  const AnnouncementsAdminPage({super.key});

  @override
  State<AnnouncementsAdminPage> createState() => _AnnouncementsAdminPageState();
}

class _AnnouncementsAdminPageState extends State<AnnouncementsAdminPage> {
  late final AnnouncementsCubit _cubit = sl<AnnouncementsCubit>();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _form([Announcement? a]) => showFormSheet<void>(
    context,
    (_) => AnnouncementFormSheet(cubit: _cubit, announcement: a),
  );

  Future<void> _onMenu(String action, Announcement a) async {
    if (action == 'edit') {
      await _form(a);
      return;
    }
    final confirmed = await confirmDelete(context, 'announcement');
    if (confirmed) await _cubit.delete(a.id);
  }

  PillTone _tone(AnnouncementLevel l) => switch (l) {
    AnnouncementLevel.info => PillTone.info,
    AnnouncementLevel.warning => PillTone.warning,
    AnnouncementLevel.critical => PillTone.danger,
  };

  @override
  Widget build(BuildContext context) => PagedScaffold<Announcement>(
    title: 'Announcements',
    cubit: _cubit,
    emptyTitle: 'No announcements',
    emptyMessage: 'Notices you publish appear as a banner for businesses.',
    emptyIcon: LucideIcons.megaphone,
    addLabel: 'New',
    onAdd: _form,
    itemBuilder: (context, a) => AdminCard(
      onTap: () => _form(a),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  children: [
                    StatusPill(a.level.label, tone: _tone(a.level)),
                    StatusPill(
                      a.isLive ? 'Live' : 'Not live',
                      tone: a.isLive ? PillTone.success : PillTone.neutral,
                    ),
                    if (!a.audienceAll)
                      StatusPill('${a.businessIds.length} businesses'),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(a.title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(a.message, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (a.startsAt != null || a.endsAt != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${formatDateTime(a.startsAt)}${a.endsAt == null ? '' : ' → ${formatDateTime(a.endsAt)}'}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (v) => _onMenu(v, a),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    ),
  );
}

class AnnouncementFormSheet extends StatefulWidget {
  const AnnouncementFormSheet({
    super.key,
    required this.cubit,
    this.announcement,
  });
  final AnnouncementsCubit cubit;
  final Announcement? announcement;

  @override
  State<AnnouncementFormSheet> createState() => _AnnouncementFormSheetState();
}

class _AnnouncementFormSheetState extends State<AnnouncementFormSheet> {
  late final _title = TextEditingController(text: widget.announcement?.title);
  late final _message = TextEditingController(
    text: widget.announcement?.message,
  );
  late AnnouncementLevel _level =
      widget.announcement?.level ?? AnnouncementLevel.info;
  late bool _all = widget.announcement?.audienceAll ?? true;
  late bool _email = widget.announcement?.sendEmail ?? false;
  late DateTime? _starts = widget.announcement?.startsAt?.toLocal();
  late DateTime? _ends = widget.announcement?.endsAt?.toLocal();
  late final Set<String> _businessIds = {...?widget.announcement?.businessIds};
  List<BusinessOption> _businesses = const [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.cubit.businesses().then((r) {
      r.fold((_) {}, (list) {
        if (mounted) setState(() => _businesses = list);
      });
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  String? _validate() {
    if (_title.text.trim().isEmpty) return 'Enter a title.';
    if (_message.text.trim().isEmpty) return 'Enter a message.';
    if (!_all && _businessIds.isEmpty) return 'Choose at least one business.';
    if (_starts != null && _ends != null && !_ends!.isAfter(_starts!)) {
      return '"Ends" must be after "Starts".';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final draft = AnnouncementDraft(
      title: _title.text.trim(),
      message: _message.text.trim(),
      level: _level,
      audienceAll: _all,
      businessIds: _businessIds.toList(),
      sendEmail: _email,
      startsAt: _starts,
      endsAt: _ends,
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    final a = widget.announcement;
    final ok = a == null
        ? await widget.cubit.create(draft)
        : await widget.cubit.update(a.id, draft);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = widget.cubit.state.feedback?.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: widget.announcement == null
        ? 'New announcement'
        : 'Edit announcement',
    submitLabel: widget.announcement == null ? 'Publish' : 'Save',
    busy: _busy,
    error: _error,
    onSubmit: _submit,
    children: [
      NeuTextField(
        controller: _title,
        label: 'Title',
        hint: 'Scheduled maintenance',
      ),
      gap,
      NeuTextField(
        controller: _message,
        label: 'Message',
        hint: 'What should businesses know?',
      ),
      gap,
      ChoiceRow<AnnouncementLevel>(
        label: 'Level',
        options: {for (final l in AnnouncementLevel.values) l: l.label},
        value: _level,
        onChanged: (v) => setState(() => _level = v),
      ),
      gap,
      ChoiceRow<bool>(
        label: 'Audience',
        options: const {true: 'All businesses', false: 'Selected businesses'},
        value: _all,
        onChanged: (v) => setState(() => _all = v),
      ),
      if (!_all) ...[
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final b in _businesses)
              FilterChip(
                label: Text(b.name),
                selected: _businessIds.contains(b.id),
                onSelected: (s) => setState(
                  () => s ? _businessIds.add(b.id) : _businessIds.remove(b.id),
                ),
              ),
          ],
        ),
      ],
      gap,
      DateTimeField(
        label: 'Starts (default: now)',
        value: _starts,
        onChanged: (v) => setState(() => _starts = v),
      ),
      gap,
      DateTimeField(
        label: 'Ends (optional)',
        value: _ends,
        onChanged: (v) => setState(() => _ends = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Also email the business owners'),
        value: _email,
        onChanged: (v) => setState(() => _email = v),
      ),
    ],
  );
}
