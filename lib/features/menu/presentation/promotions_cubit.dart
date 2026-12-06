import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/menu_entities.dart';
import '../domain/menu_usecases.dart';

enum PromoStatus { loading, ready, error }

class PromotionsState extends Equatable {
  const PromotionsState({
    this.status = PromoStatus.loading,
    this.combos = const [],
    this.offers = const [],
    this.error,
  });
  final PromoStatus status;
  final List<Combo> combos;
  final List<Offer> offers;
  final String? error;

  @override
  List<Object?> get props => [status, combos, offers, error];
}

/// Read-only combos and offers.
class PromotionsCubit extends Cubit<PromotionsState> {
  PromotionsCubit({
    required this.branchId,
    required GetCombos getCombos,
    required GetOffers getOffers,
  }) : _getCombos = getCombos,
       _getOffers = getOffers,
       super(const PromotionsState());

  final String branchId;
  final GetCombos _getCombos;
  final GetOffers _getOffers;

  Future<void> load({bool refresh = false}) async {
    if (state.status != PromoStatus.ready) emit(const PromotionsState());
    final combosFuture = _getCombos(branchId, refresh: refresh);
    final offersFuture = _getOffers(branchId, refresh: refresh);
    final combos = await combosFuture;
    final offers = await offersFuture;
    final failure =
        combos.fold((f) => f, (_) => null) ??
        offers.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(PromotionsState(status: PromoStatus.error, error: failure.message));
      return;
    }
    emit(
      PromotionsState(
        status: PromoStatus.ready,
        combos: combos.getOrElse(() => const <Combo>[]),
        offers: offers.getOrElse(() => const <Offer>[]),
      ),
    );
  }
}
