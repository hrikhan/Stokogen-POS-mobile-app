import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/announcement.dart';
import '../../domain/usecases/announcement_usecases.dart';

class LiveAnnouncementsState extends Equatable {
  const LiveAnnouncementsState({
    this.items = const [],
    this.dismissed = const {},
  });
  final List<LiveAnnouncement> items;
  final Set<String> dismissed;

  List<LiveAnnouncement> get visible =>
      items.where((a) => !dismissed.contains(a.id)).toList();

  @override
  List<Object?> get props => [items, dismissed];
}

/// Announcements for the signed-in user. Dismissals last for the app session.
/// Failures are silent: a banner is never worth blocking the app.
class LiveAnnouncementsCubit extends Cubit<LiveAnnouncementsState> {
  LiveAnnouncementsCubit(this._live) : super(const LiveAnnouncementsState());
  final GetLiveAnnouncements _live;

  Future<void> load() async {
    final r = await _live();
    r.fold(
      (_) {},
      (list) =>
          emit(LiveAnnouncementsState(items: list, dismissed: state.dismissed)),
    );
  }

  void dismiss(String id) => emit(
    LiveAnnouncementsState(
      items: state.items,
      dismissed: {...state.dismissed, id},
    ),
  );
}
