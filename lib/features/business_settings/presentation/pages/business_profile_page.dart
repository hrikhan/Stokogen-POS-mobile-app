import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business_entities.dart';
import '../../domain/usecases/settings_usecases.dart';
import '../cubit/resource_cubit.dart';
import '../widgets/edit_permission.dart';
import '../widgets/option_picker.dart';

class BusinessProfilePage extends StatelessWidget {
  const BusinessProfilePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ResourceCubit<Business>(() => sl<GetMyBusiness>()())..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  String _tz = '';
  String _currency = '';
  String _currencySymbol = '';
  String? _loadedId;
  bool _uploading = false;

  @override
  void dispose() {
    for (final c in [_name, _contact, _address, _phone, _email, _website]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Business b) {
    _name.text = b.name;
    _contact.text = b.contactPerson;
    _address.text = b.address;
    _phone.text = b.phone;
    _email.text = b.email;
    _website.text = b.website ?? '';
    _tz = b.timeZone;
    _currency = b.currency;
    _currencySymbol = b.currencySymbol;
    _loadedId = b.id;
  }

  Future<void> _pickZone() async {
    final r = await sl<GetTimeZones>()();
    if (!mounted) return;
    r.fold((f) => showAppSnack(context, f.message, error: true), (list) async {
      final o = await pickOption(
        context,
        title: 'Time zone',
        options: list,
        selectedCode: _tz,
      );
      if (o != null) setState(() => _tz = o.code);
    });
  }

  Future<void> _pickCurrency() async {
    final r = await sl<GetCurrencies>()();
    if (!mounted) return;
    r.fold((f) => showAppSnack(context, f.message, error: true), (list) async {
      final o = await pickOption(
        context,
        title: 'Currency',
        options: list,
        selectedCode: _currency,
      );
      if (o != null) {
        setState(() {
          _currency = o.code;
          _currencySymbol = o.symbol;
        });
      }
    });
  }

  Future<void> _pickLogo() async {
    final cubit = context.read<ResourceCubit<Business>>();
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (file == null) return;
    if (await File(file.path).length() > 2 * 1024 * 1024) {
      if (mounted) {
        showAppSnack(context, 'Logo must be 2 MB or smaller.', error: true);
      }
      return;
    }
    setState(() => _uploading = true);
    await cubit.save(
      () => sl<UploadBusinessLogo>()(file.path),
      notice: 'Logo updated',
    );
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final cubit = context.read<ResourceCubit<Business>>();
    await cubit.save(
      () => sl<UpdateMyBusiness>()(
        BusinessUpdate(
          name: _name.text.trim(),
          contactPerson: _contact.text.trim(),
          address: _address.text.trim(),
          phone: _phone.text.trim(),
          email: _email.text.trim(),
          website: _website.text.trim(),
          timeZone: _tz,
          currency: _currency,
        ),
      ),
      notice: 'Business profile saved',
    );
  }

  @override
  Widget build(BuildContext context) {
    final editable = canEditBusiness(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Business profile')),
      body: BlocConsumer<ResourceCubit<Business>, ResourceState<Business>>(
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
              message: s.error ?? 'Could not load your business.',
              onRetry: context.read<ResourceCubit<Business>>().load,
            );
          }
          final b = s.data!;
          if (_loadedId != b.id || (s.notice != null && !s.saving)) _fill(b);

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Center(
                child: _Logo(
                  url: b.logoUrl,
                  name: b.name,
                  busy: _uploading,
                  onTap: editable ? _pickLogo : null,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (!editable)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.lg),
                  child: StatusPill(
                    'View only',
                    tone: PillTone.warning,
                    icon: LucideIcons.lock,
                  ),
                ),
              NeuTextField(
                controller: _name,
                label: 'Business name',
                prefixIcon: LucideIcons.store,
                enabled: editable,
              ),
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _contact,
                label: 'Contact person',
                prefixIcon: LucideIcons.user,
                enabled: editable,
              ),
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _phone,
                label: 'Phone',
                prefixIcon: LucideIcons.phone,
                keyboardType: TextInputType.phone,
                enabled: editable,
              ),
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _email,
                label: 'Business email',
                prefixIcon: LucideIcons.mail,
                keyboardType: TextInputType.emailAddress,
                enabled: editable,
              ),
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _address,
                label: 'Address',
                prefixIcon: LucideIcons.mapPin,
                enabled: editable,
              ),
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _website,
                label: 'Website',
                hint: 'https://',
                prefixIcon: LucideIcons.globe,
                keyboardType: TextInputType.url,
                enabled: editable,
              ),
              const SizedBox(height: AppSpacing.lg),
              PickerField(
                label: 'Time zone',
                value: _tz,
                icon: LucideIcons.clock,
                onTap: editable ? _pickZone : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              PickerField(
                label: 'Currency',
                value: _currency.isEmpty ? '' : '$_currency  $_currencySymbol',
                icon: LucideIcons.coins,
                onTap: editable ? _pickCurrency : null,
              ),
              if (editable) ...[
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Changing the currency does not convert existing amounts.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: AppSpacing.xl),
                NeuButton(
                  label: 'Save changes',
                  icon: LucideIcons.save,
                  loading: s.saving,
                  onPressed: _save,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({
    required this.url,
    required this.name,
    required this.busy,
    required this.onTap,
  });
  final String? url;
  final String name;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: busy ? null : onTap,
    child: Stack(
      alignment: Alignment.bottomRight,
      children: [
        NeuContainer(
          radius: 48,
          padding: const EdgeInsets.all(6),
          child: CircleAvatar(
            radius: 46,
            backgroundColor: AppColors.brandSoft,
            backgroundImage: url == null ? null : NetworkImage(url!),
            child: busy
                ? const CircularProgressIndicator()
                : url == null
                ? Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandStrong,
                    ),
                  )
                : null,
          ),
        ),
        if (onTap != null)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.brand,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.camera,
              size: 16,
              color: Colors.white,
            ),
          ),
      ],
    ),
  );
}
