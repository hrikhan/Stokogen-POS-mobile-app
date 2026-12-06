import 'package:flutter/material.dart';

import '../tokens/app_tokens.dart';
import '../tokens/neu_theme_extension.dart';

enum NeuDepth { raised, raisedSm, inset }

/// Base neumorphic surface. Raised uses a light/dark shadow pair;
/// inset is approximated with a gradient + hairline (cheap, no custom painter).
class NeuContainer extends StatelessWidget {
  const NeuContainer({
    super.key,
    required this.child,
    this.depth = NeuDepth.raised,
    this.padding,
    this.radius = AppRadius.lg,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final NeuDepth depth;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final neu = context.neu;
    final base = color ?? neu.base;
    final br = BorderRadius.circular(radius);

    final BoxDecoration deco;
    switch (depth) {
      case NeuDepth.raised:
      case NeuDepth.raisedSm:
        final big = depth == NeuDepth.raised;
        final blur = big ? 16.0 : 8.0;
        final off = big ? 8.0 : 4.0;
        deco = BoxDecoration(
          color: base,
          borderRadius: br,
          border: borderColor == null
              ? null
              : Border.all(color: borderColor!, width: 2),
          boxShadow: [
            BoxShadow(
              color: neu.dark,
              blurRadius: blur,
              offset: Offset(off, off),
            ),
            BoxShadow(
              color: neu.light,
              blurRadius: blur,
              offset: Offset(-off, -off),
            ),
          ],
        );
      case NeuDepth.inset:
        deco = BoxDecoration(
          borderRadius: br,
          border: Border.all(
            color: borderColor ?? neu.dark.withValues(alpha: 0.55),
            width: borderColor == null ? 1 : 2,
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(base, neu.dark, 0.55)!,
              Color.lerp(base, neu.light, 0.35)!,
            ],
          ),
        );
    }

    return AnimatedContainer(
      duration: AppMotion.press,
      curve: AppMotion.curve,
      padding: padding,
      decoration: deco,
      child: child,
    );
  }
}
