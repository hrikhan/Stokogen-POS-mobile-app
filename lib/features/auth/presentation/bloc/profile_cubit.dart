import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/profile_repository.dart';

/// Loads the business name for the profile page (null = unavailable).
class ProfileCubit extends Cubit<String?> {
  ProfileCubit(this._repo) : super(null);
  final ProfileRepository _repo;

  Future<void> load() async {
    final r = await _repo.getBusinessName();
    r.fold((_) {}, emit);
  }
}
