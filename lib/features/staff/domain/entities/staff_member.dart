import 'package:equatable/equatable.dart';

import '../../../auth/domain/entities/user.dart';

class StaffMember extends Equatable {
  const StaffMember({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.active,
    this.userId,
    this.phone,
    this.branchId,
    this.joinDate,
  });

  final String id;
  final String? userId;
  final String fullName;
  final String email;
  final String? phone;
  final String? branchId;
  final String? joinDate; // yyyy-MM-dd
  final UserRole role;
  final bool active;

  @override
  List<Object?> get props => [
    id,
    userId,
    fullName,
    email,
    phone,
    branchId,
    joinDate,
    role,
    active,
  ];
}

/// Fields sent when creating/updating staff. Null id = create.
class StaffInput extends Equatable {
  const StaffInput({
    this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.active,
    required this.joinDate,
    this.phone,
    this.branchId,
  });

  final String? id;
  final String fullName;
  final String email;
  final String? phone;
  final String? branchId;
  final String joinDate;
  final UserRole role;
  final bool active;

  @override
  List<Object?> get props => [
    id,
    fullName,
    email,
    phone,
    branchId,
    joinDate,
    role,
    active,
  ];
}
