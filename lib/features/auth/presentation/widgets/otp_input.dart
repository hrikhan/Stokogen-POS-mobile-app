import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/design_system/design_system.dart';

/// 6-digit one-time-code field (inset, big spaced digits).
class OtpInput extends StatelessWidget {
  const OtpInput({
    super.key,
    required this.controller,
    this.onCompleted,
    this.enabled = true,
  });
  final TextEditingController controller;
  final ValueChanged<String>? onCompleted;
  final bool enabled;

  @override
  Widget build(BuildContext context) => NeuContainer(
    depth: NeuDepth.inset,
    radius: AppRadius.md,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    child: TextField(
      controller: controller,
      enabled: enabled,
      autofocus: true,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      style: const TextStyle(
        fontSize: 28,
        letterSpacing: 14,
        fontWeight: FontWeight.w700,
      ),
      decoration: const InputDecoration(
        border: InputBorder.none,
        hintText: '······',
        contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
      ),
      onChanged: (v) {
        if (v.length == 6) onCompleted?.call(v);
      },
    ),
  );
}
