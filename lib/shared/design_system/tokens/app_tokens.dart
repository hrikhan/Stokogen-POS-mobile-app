import 'package:flutter/material.dart';

class AppSpacing {
  const AppSpacing._();
  static const double xs = 4,
      sm = 8,
      md = 12,
      lg = 16,
      xl = 24,
      xxl = 32,
      xxxl = 40;
}

class AppRadius {
  const AppRadius._();
  static const double sm = 10, md = 14, lg = 20, xl = 28, pill = 999;
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get lgAll => BorderRadius.circular(lg);
}

class AppMotion {
  const AppMotion._();
  static const press = Duration(milliseconds: 120);
  static const transition = Duration(milliseconds: 220);
  static const curve = Curves.easeOutCubic;
}
