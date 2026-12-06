import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';

/// Elapsed time since the ticket was received. Turns warning at
/// [warnAfter] and danger at [dangerAfter] while the ticket is active.
class TicketAgeBadge extends StatefulWidget {
  const TicketAgeBadge({
    super.key,
    required this.since,
    required this.active,
    this.warnAfter = const Duration(minutes: 10),
    this.dangerAfter = const Duration(minutes: 20),
  });

  final DateTime since;
  final bool active;
  final Duration warnAfter;
  final Duration dangerAfter;

  @override
  State<TicketAgeBadge> createState() => _TicketAgeBadgeState();
}

class _TicketAgeBadgeState extends State<TicketAgeBadge> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  static String fmt(Duration d) {
    if (d.inHours >= 1) {
      return '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';
    }
    return '${d.inMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final age = DateTime.now().difference(widget.since);
    final tone = !widget.active
        ? PillTone.neutral
        : age >= widget.dangerAfter
        ? PillTone.danger
        : age >= widget.warnAfter
        ? PillTone.warning
        : PillTone.success;
    return StatusPill(fmt(age), tone: tone, icon: LucideIcons.timer);
  }
}
