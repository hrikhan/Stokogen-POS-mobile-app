import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

/// Can this user change business-level settings right now?
/// Business admin only, and never while the subscription is read-only.
bool canEditBusiness(BuildContext context) {
  final u = context.read<AuthBloc>().state.user;
  return u != null && u.role == UserRole.businessAdmin && !u.isReadOnly;
}

/// Branch edit is allowed for business admin and manager (own branch).
bool canEditBranches(BuildContext context) {
  final u = context.read<AuthBloc>().state.user;
  return u != null &&
      (u.role == UserRole.businessAdmin || u.role == UserRole.manager) &&
      !u.isReadOnly;
}

bool isBusinessAdmin(BuildContext context) =>
    context.read<AuthBloc>().state.user?.role == UserRole.businessAdmin;
