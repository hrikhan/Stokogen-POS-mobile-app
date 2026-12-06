import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../customers/domain/customer_entities.dart';
import '../customer_picker_cubit.dart';

/// Bottom sheet: search a customer or create a new one. Pops the [Customer].
Future<Customer?> pickCustomer(BuildContext context, String branchId) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider(
      create: (_) => sl<CustomerPickerCubit>(param1: branchId)..load(),
      child: const _Sheet(),
    ),
  );
}

class _Sheet extends StatefulWidget {
  const _Sheet();

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  bool _creating = false;
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CustomerPickerCubit>();
    return BlocConsumer<CustomerPickerCubit, CustomerPickerState>(
      listenWhen: (p, c) => c.created != null,
      listener: (context, s) => Navigator.pop(context, s.created),
      builder: (context, s) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          ),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _creating ? 'New customer' : 'Choose customer',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _creating = !_creating),
                      icon: Icon(
                        _creating ? LucideIcons.search : LucideIcons.userPlus,
                        size: 16,
                      ),
                      label: Text(_creating ? 'Search' : 'New'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (s.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      s.error!,
                      style: const TextStyle(color: AppColors.dangerDark),
                    ),
                  ),
                if (_creating) ...[
                  NeuTextField(
                    controller: _name,
                    label: 'Full name',
                    prefixIcon: LucideIcons.user,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  NeuTextField(
                    controller: _phone,
                    label: 'Phone (optional)',
                    prefixIcon: LucideIcons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  NeuButton(
                    label: 'Save & select',
                    loading: s.creating,
                    onPressed: () => cubit.create(_name.text, _phone.text),
                  ),
                ] else ...[
                  NeuTextField(
                    hint: 'Search name, phone or email',
                    prefixIcon: LucideIcons.search,
                    onChanged: cubit.onQuery,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: s.loading && s.results.isEmpty
                        ? const SkeletonList(count: 4, itemHeight: 56)
                        : s.results.isEmpty
                        ? const EmptyState(
                            icon: LucideIcons.userSearch,
                            title: 'No customers found',
                            message: 'Tap New to add one.',
                          )
                        : ListView.separated(
                            itemCount: s.results.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final c = s.results[i];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.brandSoft,
                                  child: Text(
                                    c.initials,
                                    style: const TextStyle(
                                      color: AppColors.brandStrong,
                                    ),
                                  ),
                                ),
                                title: Text(c.fullName),
                                subtitle: Text(
                                  c.phone.isEmpty ? c.email : c.phone,
                                ),
                                onTap: () => Navigator.pop(context, c),
                              );
                            },
                          ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
