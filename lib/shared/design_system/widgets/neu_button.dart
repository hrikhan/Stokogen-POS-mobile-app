import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_tokens.dart';
import 'neu_container.dart';

enum NeuButtonStyle { primary, secondary }

/// Primary = filled brand gradient (high contrast CTA).
/// Secondary = raised neumorphic that sinks to inset while pressed.
class NeuButton extends StatefulWidget {
  const NeuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = NeuButtonStyle.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final NeuButtonStyle style;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  State<NeuButton> createState() => _NeuButtonState();
}

class _NeuButtonState extends State<NeuButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _set(bool v) {
    if (_pressed != v && _enabled) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final isPrimary = widget.style == NeuButtonStyle.primary;
    final fg = isPrimary ? Colors.white : AppColors.brandStrong;

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.loading)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        else ...[
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 20, color: fg),
            const SizedBox(width: AppSpacing.sm),
          ],
          Text(
            widget.label,
            style: TextStyle(
              color: fg,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );

    final Widget surface = isPrimary
        ? AnimatedContainer(
            duration: AppMotion.press,
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              gradient: const LinearGradient(
                colors: [AppColors.brand, AppColors.brandStrong],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: _pressed || !_enabled
                  ? const []
                  : [
                      BoxShadow(
                        color: AppColors.brand.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: content,
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: NeuContainer(
              depth: _pressed ? NeuDepth.inset : NeuDepth.raisedSm,
              radius: AppRadius.md,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: content,
            ),
          );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: Opacity(
        opacity: widget.onPressed == null ? 0.5 : 1,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _set(true),
          onTapCancel: () => _set(false),
          onTapUp: (_) => _set(false),
          onTap: _enabled
              ? () {
                  HapticFeedback.lightImpact();
                  widget.onPressed!();
                }
              : null,
          child: surface,
        ),
      ),
    );
  }
}
