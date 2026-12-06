import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/customer_entities.dart';
import '../customer_form_cubit.dart';

/// Create (customer == null) or edit. Pops the saved [Customer].
class CustomerFormPage extends StatelessWidget {
  const CustomerFormPage({super.key, this.customer});
  final Customer? customer;

  @override
  Widget build(BuildContext context) {
    final branchId = context.read<BranchCubit>().state.selected!.id;
    return BlocProvider(
      create: (_) => sl<CustomerFormCubit>(param1: branchId),
      child: _Form(customer: customer),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({this.customer});
  final Customer? customer;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _name = TextEditingController(text: widget.customer?.fullName);
  late final _phone = TextEditingController(text: widget.customer?.phone);
  late final _email = TextEditingController(text: widget.customer?.email);
  late final _address = TextEditingController(text: widget.customer?.address);

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.customer != null;
    return BlocConsumer<CustomerFormCubit, CustomerFormState>(
      listenWhen: (p, c) => c.saved != null,
      listener: (c, s) => c.pop(s.saved),
      builder: (context, s) => Scaffold(
        appBar: AppBar(title: Text(editing ? 'Edit customer' : 'New customer')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            if (s.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Text(
                  s.error!,
                  style: const TextStyle(color: AppColors.dangerDark),
                ),
              ),
            NeuTextField(
              controller: _name,
              label: 'Full name',
              prefixIcon: LucideIcons.user,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _phone,
              label: 'Phone',
              prefixIcon: LucideIcons.phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _email,
              label: 'Email (optional)',
              prefixIcon: LucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _address,
              label: 'Address (optional)',
              prefixIcon: LucideIcons.mapPin,
            ),
            const SizedBox(height: AppSpacing.xl),
            NeuButton(
              label: editing ? 'Save changes' : 'Create customer',
              loading: s.busy,
              onPressed: () => context.read<CustomerFormCubit>().submit(
                CustomerDraft(
                  fullName: _name.text.trim(),
                  phone: _phone.text.trim(),
                  email: _email.text.trim(),
                  address: _address.text.trim(),
                ),
                customerId: widget.customer?.id,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
