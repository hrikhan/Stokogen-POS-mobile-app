import 'package:equatable/equatable.dart';

class BusinessFilter extends Equatable {
  const BusinessFilter({this.search = '', this.status});
  final String search;

  /// active | grace | expired | suspended | none
  final String? status;

  BusinessFilter copyWith({
    String? search,
    String? status,
    bool clearStatus = false,
  }) => BusinessFilter(
    search: search ?? this.search,
    status: clearStatus ? null : (status ?? this.status),
  );

  @override
  List<Object?> get props => [search, status];
}

class PaymentsFilter extends Equatable {
  const PaymentsFilter({this.kind, this.search = ''});

  /// PAYMENT | REFUND
  final String? kind;
  final String search;

  PaymentsFilter copyWith({
    String? kind,
    bool clearKind = false,
    String? search,
  }) => PaymentsFilter(
    kind: clearKind ? null : (kind ?? this.kind),
    search: search ?? this.search,
  );

  @override
  List<Object?> get props => [kind, search];
}
