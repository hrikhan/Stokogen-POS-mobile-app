import 'package:flutter/material.dart';

import '../../../../shared/design_system/design_system.dart';

class BarDatum {
  const BarDatum(this.label, this.value);
  final String label;
  final double value;
}

/// Lightweight bar chart (no chart package). Highest bar uses the brand color.
class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({
    super.key,
    required this.data,
    this.height = 160,
    this.valueFormatter,
  });

  final List<BarDatum> data;
  final double height;
  final String Function(double v)? valueFormatter;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return SizedBox(height: height);
    final max = data
        .map((e) => e.value)
        .fold<double>(0, (a, b) => b > a ? b : a);
    final denom = max <= 0 ? 1 : max;
    // Thin out labels so they never collide.
    final step = (data.length / 6).ceil().clamp(1, 1000);

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < data.length; i++)
            Expanded(
              child: Semantics(
                label:
                    '${data[i].label}: ${valueFormatter?.call(data[i].value) ?? data[i].value}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: FractionallySizedBox(
                          heightFactor: (data[i].value / denom).clamp(
                            0.02,
                            1.0,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: data[i].value == max
                                    ? const [
                                        AppColors.brand,
                                        AppColors.brandStrong,
                                      ]
                                    : [
                                        AppColors.brand.withValues(alpha: 0.45),
                                        AppColors.brand.withValues(alpha: 0.25),
                                      ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 14,
                        child: i % step == 0
                            ? Text(
                                data[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                softWrap: false,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
