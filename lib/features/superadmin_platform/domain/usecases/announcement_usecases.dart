import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/announcement.dart';
import '../repositories/platform_repositories.dart';

class ListAnnouncements {
  const ListAnnouncements(this._r);
  final AnnouncementsRepository _r;
  Future<Either<Failure, Paginated<Announcement>>> call({
    int page = 1,
    String? search,
  }) => _r.list(page: page, search: search);
}

class CreateAnnouncement {
  const CreateAnnouncement(this._r);
  final AnnouncementsRepository _r;
  Future<Either<Failure, Announcement>> call(AnnouncementDraft d) =>
      _r.create(d);
}

class UpdateAnnouncement {
  const UpdateAnnouncement(this._r);
  final AnnouncementsRepository _r;
  Future<Either<Failure, Announcement>> call(String id, AnnouncementDraft d) =>
      _r.update(id, d);
}

class DeleteAnnouncement {
  const DeleteAnnouncement(this._r);
  final AnnouncementsRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.delete(id);
}

class GetBusinessOptions {
  const GetBusinessOptions(this._r);
  final AnnouncementsRepository _r;
  Future<Either<Failure, List<BusinessOption>>> call() => _r.businessOptions();
}

class GetLiveAnnouncements {
  const GetLiveAnnouncements(this._r);
  final AnnouncementsRepository _r;
  Future<Either<Failure, List<LiveAnnouncement>>> call() => _r.live();
}
