import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business_entities.dart';
import '../../domain/usecases/settings_usecases.dart';
import '../cubit/resource_cubit.dart';
import '../widgets/edit_permission.dart';

class LoyaltyPage extends StatelessWidget {
  const LoyaltyPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ResourceCubit<LoyaltySettings>(() => sl<GetLoyaltySettings>()())
          ..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _earnPoints = TextEditingController();
  final _earnPer = TextEditingController();
  final _pointValue = TextEditingController();
  final _minRedeem = TextEditingController();
  final _maxPercent = TextEditingController();
  bool _enabled = false;
  bool _filled = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _earnPoints,
      _earnPer,
      _pointValue,
      _minRedeem,
      _maxPercent,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(LoyaltySettings s) {
    _enabled = s.isEnabled;
    _earnPoints.text = '${s.earnPoints}';
    _earnPer.text = s.earnPerAmount;
    _pointValue.text = s.pointValue;
    _minRedeem.text = '${s.minRedeemPoints}';
    _maxPercent.text = '${s.maxRedeemPercent}';
    _filled = true;
  }

  Future<void> _save() async {
    final ep = int.tryParse(_earnPoints.text.trim());
    final per = double.tryParse(_earnPer.text.trim());
    final pv = double.tryParse(_pointValue.text.trim());
    final min = int.tryParse(_minRedeem.text.trim());
    final max = int.tryParse(_maxPercent.text.trim());
    String? err;
    if (ep == null || ep < 0) {
      err = 'Points earned must be a whole number.';
    } else if (per == null || per <= 0) {
      err = 'Spend amount must be greater than 0.';
    } else if (pv == null || pv < 0) {
      err = 'Point value must be a number.';
    } else if (min == null || min < 0) {
      err = 'Minimum points must be a whole number.';
    } else if (max == null || max < 1 || max > 100) {
      err = 'Maximum % must be between 1 and 100.';
    }
    setState(() => _error = err);
    if (err != null) return;
    FocusScope.of(context).unfocus();
    await context.read<ResourceCubit<LoyaltySettings>>().save(
      () => sl<UpdateLoyaltySettings>()(
        LoyaltySettings(
          isEnabled: _enabled,
          earnPoints: ep!,
          earnPerAmount: per!.toStringAsFixed(2),
          pointValue: pv!.toStringAsFixed(2),
          minRedeemPoints: min!,
          maxRedeemPercent: max!,
        ),
      ),
      notice: 'Loyalty settings saved',
    );
  }

  @override
  Widget build(BuildContext context) {
    final editable = canEditBusiness(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Loyalty program')),
      body: BlocConsumer<ResourceCubit<LoyaltySettings>, ResourceState<LoyaltySettings>>(
        listenWhen: (p, c) =>
            c.notice != null ||
            (c.error != null &&
                c.status == ResourceStatus.ready &&
                p.error != c.error),
        listener: (context, s) {
          if (s.notice != null) showAppSnack(context, s.notice!);
          if (s.error != null && s.status == ResourceStatus.ready) {
            showAppSnack(context, s.error!, error: true);
          }
        },
        builder: (context, s) {
          if (s.status == ResourceStatus.loading) {
            return const SkeletonList(count: 4, itemHeight: 90);
          }
          if (s.status == ResourceStatus.error || s.data == null) {
            return ErrorState(
              message: s.error ?? 'Could not load loyalty settings.',
              onRetry: context.read<ResourceCubit<LoyaltySettings>>().load,
            );
          }
          if (!_filled) _fill(s.data!);
          // Live explanation of the current rule.
          final example =
              'Customers earn ${_earnPoints.text} point(s) for every ${_earnPer.text} spent. '
              '1 point is worth ${_pointValue.text}. Points can pay up to ${_maxPercent.text}% of a bill'
              '${(int.tryParse(_minRedeem.text) ?? 0) > 0 ? ', minimum ${_minRedeem.text} points per redemption' : ''}.';
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              NeuContainer(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    const Icon(LucideIcons.gift, color: AppColors.brand),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Enable loyalty points',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Switch(
                      value: _enabled,
                      onChanged: editable
                          ? (v) => setState(() => _enabled = v)
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Opacity(
                opacity: _enabled ? 1 : 0.5,
                child: IgnorePointer(
                  ignoring: !_enabled || !editable,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: NeuTextField(
                              controller: _earnPoints,
                              label: 'Points earned',
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: NeuTextField(
                              controller: _earnPer,
                              label: 'Per amount spent',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      NeuTextField(
                        controller: _pointValue,
                        label: 'Money value of 1 point',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: NeuTextField(
                              controller: _minRedeem,
                              label: 'Min. points to redeem',
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: NeuTextField(
                              controller: _maxPercent,
                              label: 'Max % of bill',
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.brandSoft,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      LucideIcons.info,
                      size: 16,
                      color: AppColors.brandStrong,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _enabled
                            ? example
                            : 'Loyalty is off. Customers earn and spend no points.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.brandStrong,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.dangerDark),
                ),
              ],
              if (editable) ...[
                const SizedBox(height: AppSpacing.xl),
                NeuButton(
                  label: 'Save settings',
                  icon: LucideIcons.save,
                  loading: s.saving,
                  onPressed: _save,
                ),
              ] else
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.lg),
                  child: Center(
                    child: StatusPill(
                      'View only',
                      tone: PillTone.warning,
                      icon: LucideIcons.lock,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
