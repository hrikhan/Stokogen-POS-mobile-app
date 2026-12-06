import 'package:flutter/material.dart';

import '../../../shared/design_system/design_system.dart';
import '../../auth/domain/entities/user.dart';
import '../domain/table_entities.dart';

/// Admin/manager can create, edit and delete tables.
bool canManageTables(User? u) =>
    u != null &&
    !u.isReadOnly &&
    (u.role == UserRole.businessAdmin || u.role == UserRole.manager);

/// Staff who can free a table after service.
bool canReleaseTables(User? u) =>
    u != null &&
    !u.isReadOnly &&
    (u.role == UserRole.businessAdmin ||
        u.role == UserRole.manager ||
        u.role == UserRole.cashier);

Color statusColor(TableStatus s) => switch (s) {
  TableStatus.available => AppColors.success,
  TableStatus.occupied => AppColors.danger,
  TableStatus.reserved => AppColors.info,
};

PillTone statusTone(TableStatus s) => switch (s) {
  TableStatus.available => PillTone.success,
  TableStatus.occupied => PillTone.danger,
  TableStatus.reserved => PillTone.info,
};
