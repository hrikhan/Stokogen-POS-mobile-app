import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'states.dart';

/// Placeholder for destinations whose feature is not built yet.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: EmptyState(
      icon: LucideIcons.hammer,
      title: '$title is coming soon',
      message: 'This module is being built.',
    ),
  );
}
