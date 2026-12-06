import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Per-theme neumorphic palette, available via `Theme.of(context).extension<NeuColors>()`.
@immutable
class NeuColors extends ThemeExtension<NeuColors> {
  const NeuColors({
    required this.base,
    required this.light,
    required this.dark,
  });

  final Color base;
  final Color light;
  final Color dark;

  static const lightTheme = NeuColors(
    base: AppColors.canvas,
    light: AppColors.shadowLight,
    dark: AppColors.shadowDark,
  );
  static const darkTheme = NeuColors(
    base: AppColors.canvasDark,
    light: AppColors.shadowLightDark,
    dark: AppColors.shadowDarkDark,
  );

  @override
  NeuColors copyWith({Color? base, Color? light, Color? dark}) => NeuColors(
    base: base ?? this.base,
    light: light ?? this.light,
    dark: dark ?? this.dark,
  );

  @override
  NeuColors lerp(ThemeExtension<NeuColors>? other, double t) {
    if (other is! NeuColors) return this;
    return NeuColors(
      base: Color.lerp(base, other.base, t)!,
      light: Color.lerp(light, other.light, t)!,
      dark: Color.lerp(dark, other.dark, t)!,
    );
  }
}

extension NeuContext on BuildContext {
  NeuColors get neu => Theme.of(this).extension<NeuColors>()!;
}
