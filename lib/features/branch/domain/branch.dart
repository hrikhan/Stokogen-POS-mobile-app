import 'package:equatable/equatable.dart';

class Branch extends Equatable {
  const Branch({
    required this.id,
    required this.name,
    required this.timeZone,
    required this.vatPercent,
    required this.currencyCode,
    this.address,
    this.phone,
    this.status = 'active',
    this.openingTime,
    this.closingTime,
  });

  final String id;
  final String name;
  final String timeZone;
  final String vatPercent;
  final String currencyCode;
  final String? address;
  final String? phone;
  final String status;
  final String? openingTime;
  final String? closingTime;

  @override
  List<Object?> get props => [
    id,
    name,
    timeZone,
    vatPercent,
    currencyCode,
    address,
    phone,
    status,
  ];
}
