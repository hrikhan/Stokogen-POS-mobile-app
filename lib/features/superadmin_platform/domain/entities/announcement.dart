import 'package:equatable/equatable.dart';

enum AnnouncementLevel {
  info,
  warning,
  critical;

  static AnnouncementLevel fromApi(String? v) => switch (v) {
    'WARNING' => warning,
    'CRITICAL' => critical,
    _ => info,
  };

  String get api => name.toUpperCase();
  String get label => switch (this) {
    info => 'Info',
    warning => 'Warning',
    critical => 'Critical',
  };
}

/// What every signed-in user sees as a banner (`GET /api/announcements/`).
class LiveAnnouncement extends Equatable {
  const LiveAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    required this.level,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final String title;
  final String message;
  final AnnouncementLevel level;
  final DateTime? startsAt;
  final DateTime? endsAt;

  @override
  List<Object?> get props => [id, title, message, level, startsAt, endsAt];
}

/// Admin view of an announcement (live or not).
class Announcement extends Equatable {
  const Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.level,
    required this.audienceAll,
    required this.businessIds,
    required this.isLive,
    required this.sendEmail,
    this.startsAt,
    this.endsAt,
    this.emailedAt,
  });

  final String id;
  final String title;
  final String message;
  final AnnouncementLevel level;

  /// `true` = audience `ALL`, `false` = `SELECTED`.
  final bool audienceAll;
  final List<String> businessIds;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool isLive;
  final bool sendEmail;
  final DateTime? emailedAt;

  @override
  List<Object?> get props => [
    id,
    title,
    message,
    level,
    audienceAll,
    businessIds,
    startsAt,
    endsAt,
    isLive,
    sendEmail,
    emailedAt,
  ];
}

class AnnouncementDraft extends Equatable {
  const AnnouncementDraft({
    required this.title,
    required this.message,
    required this.level,
    required this.audienceAll,
    required this.businessIds,
    required this.sendEmail,
    this.startsAt,
    this.endsAt,
  });

  final String title;
  final String message;
  final AnnouncementLevel level;
  final bool audienceAll;
  final List<String> businessIds;
  final bool sendEmail;
  final DateTime? startsAt;
  final DateTime? endsAt;

  @override
  List<Object?> get props => [
    title,
    message,
    level,
    audienceAll,
    businessIds,
    sendEmail,
    startsAt,
    endsAt,
  ];
}

/// A business a selected-audience announcement can target.
class BusinessOption extends Equatable {
  const BusinessOption(this.id, this.name);
  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
