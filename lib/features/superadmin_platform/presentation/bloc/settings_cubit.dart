import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/platform_admin.dart';
import '../../domain/usecases/admin_usecases.dart';
import 'paged_list_cubit.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.settings,
    this.loading = false,
    this.saving = false,
    this.error,
    this.feedback,
    this.saved = false,
  });
  final PlatformSettings? settings;
  final bool loading;
  final bool saving;
  final String? error;
  final Feedback? feedback;
  final bool saved;

  SettingsState copyWith({
    PlatformSettings? settings,
    bool? loading,
    bool? saving,
    String? error,
    Feedback? feedback,
    bool? saved,
  }) => SettingsState(
    settings: settings ?? this.settings,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    error: error,
    feedback: feedback ?? this.feedback,
    saved: saved ?? false,
  );

  @override
  List<Object?> get props => [
    settings,
    loading,
    saving,
    error,
    feedback,
    saved,
  ];
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._get, this._update) : super(const SettingsState());
  final GetPlatformSettings _get;
  final UpdatePlatformSettings _update;
  int _fb = 0;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final r = await _get();
    r.fold(
      (f) => emit(state.copyWith(loading: false, error: f.message)),
      (s) => emit(state.copyWith(loading: false, settings: s)),
    );
  }

  /// Send only what changed. `null` number = back to server default.
  Future<void> save(Map<String, Object?> changes) async {
    if (changes.isEmpty) {
      emit(state.copyWith(feedback: Feedback(++_fb, 'Nothing to save')));
      return;
    }
    emit(state.copyWith(saving: true));
    final r = await _update(changes);
    r.fold(
      (f) => emit(
        state.copyWith(
          saving: false,
          feedback: Feedback(++_fb, f.message, isError: true),
        ),
      ),
      (s) => emit(
        state.copyWith(
          saving: false,
          settings: s,
          saved: true,
          feedback: Feedback(++_fb, 'Settings saved'),
        ),
      ),
    );
  }
}
