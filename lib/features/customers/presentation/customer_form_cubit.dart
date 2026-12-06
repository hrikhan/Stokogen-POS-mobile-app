import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/customer_entities.dart';
import '../domain/customer_usecases.dart';

class CustomerFormState extends Equatable {
  const CustomerFormState({this.busy = false, this.error, this.saved});
  final bool busy;
  final String? error;
  final Customer? saved;

  @override
  List<Object?> get props => [busy, error, saved];
}

class CustomerFormCubit extends Cubit<CustomerFormState> {
  CustomerFormCubit(this._save, this.branchId)
    : super(const CustomerFormState());
  final SaveCustomer _save;
  final String branchId;

  Future<void> submit(CustomerDraft d, {String? customerId}) async {
    if (d.fullName.trim().isEmpty) {
      emit(const CustomerFormState(error: 'Enter the customer name.'));
      return;
    }
    if (d.email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(d.email)) {
      emit(const CustomerFormState(error: 'Enter a valid email address.'));
      return;
    }
    emit(const CustomerFormState(busy: true));
    final r = await _save(branchId, d, customerId: customerId);
    emit(
      r.fold(
        (f) => CustomerFormState(error: f.message),
        (c) => CustomerFormState(saved: c),
      ),
    );
  }
}
