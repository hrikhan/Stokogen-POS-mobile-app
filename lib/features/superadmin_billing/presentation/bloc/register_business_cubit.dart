import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/business.dart';
import '../../domain/usecases/billing_usecases.dart';

class RegisterBusinessState extends Equatable {
  const RegisterBusinessState({
    this.loadingOptions = true,
    this.plans = const [],
    this.timeZones = const [],
    this.currencies = const [],
    this.submitting = false,
    this.error,
    this.successMessage,
  });
  final bool loadingOptions;
  final List<Plan> plans;
  final List<String> timeZones;
  final List<({String code, String name})> currencies;
  final bool submitting;
  final String? error;
  final String? successMessage;

  RegisterBusinessState copyWith({
    bool? loadingOptions,
    List<Plan>? plans,
    List<String>? timeZones,
    List<({String code, String name})>? currencies,
    bool? submitting,
    String? error,
    String? successMessage,
  }) => RegisterBusinessState(
    loadingOptions: loadingOptions ?? this.loadingOptions,
    plans: plans ?? this.plans,
    timeZones: timeZones ?? this.timeZones,
    currencies: currencies ?? this.currencies,
    submitting: submitting ?? this.submitting,
    error: error,
    successMessage: successMessage,
  );

  @override
  List<Object?> get props => [
    loadingOptions,
    plans,
    timeZones,
    currencies,
    submitting,
    error,
    successMessage,
  ];
}

class RegisterBusinessCubit extends Cubit<RegisterBusinessState> {
  RegisterBusinessCubit(
    this._plans,
    this._zones,
    this._currencies,
    this._register,
  ) : super(const RegisterBusinessState());
  final GetPlans _plans;
  final GetTimeZones _zones;
  final GetCurrencies _currencies;
  final RegisterBusiness _register;

  Future<void> loadOptions() async {
    final results = await Future.wait([_plans(), _zones(), _currencies()]);
    emit(
      state.copyWith(
        loadingOptions: false,
        plans: results[0].fold((_) => <Plan>[], (v) => v as List<Plan>),
        timeZones: results[1].fold((_) => <String>[], (v) => v as List<String>),
        currencies: results[2].fold(
          (_) => <({String code, String name})>[],
          (v) => v as List<({String code, String name})>,
        ),
      ),
    );
  }

  Future<void> submit(RegisterBusinessInput input) async {
    if (state.submitting) return;
    emit(state.copyWith(submitting: true));
    (await _register(input)).fold(
      (f) => emit(state.copyWith(submitting: false, error: f.message)),
      (m) => emit(state.copyWith(submitting: false, successMessage: m)),
    );
  }
}
