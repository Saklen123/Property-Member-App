import '../../../announcements/data/announcement_repository.dart';

class SocietyAdminAnnouncement {
  const SocietyAdminAnnouncement({
    required this.id,
    required this.type,
    required this.brief,
    required this.detail,
    required this.recipients,
    required this.includeManagers,
    required this.replyToEmail,
    required this.expiresAt,
    required this.scheduledAt,
    required this.attachments,
    required this.attachmentUrls,
    required this.status,
    required this.createdByName,
    required this.approvedByName,
    required this.postedAt,
    required this.retiredAt,
    required this.rejectionNote,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String type;
  final String brief;
  final String? detail;
  final String recipients;
  final bool includeManagers;
  final String? replyToEmail;
  final DateTime? expiresAt;
  final DateTime? scheduledAt;
  final List<AnnouncementAttachment> attachments;
  final List<String> attachmentUrls;
  final String status;
  final String createdByName;
  final String? approvedByName;
  final DateTime? postedAt;
  final DateTime? retiredAt;
  final String? rejectionNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get canEdit => status == 'DRAFT' || status == 'PENDING_APPROVAL';

  List<AnnouncementAttachment> get allAttachments => attachments.isNotEmpty
      ? attachments
      : attachmentUrls.map(AnnouncementAttachment.fromLegacyUrl).toList();

  factory SocietyAdminAnnouncement.fromJson(Object? value) {
    final json = _object(value, 'announcement');
    final type = _string(json, 'type', 'announcement');
    if (!const {'FM', 'GENERAL', 'SOCIETY'}.contains(type)) {
      throw FormatException('Unknown announcement type: $type');
    }
    final status = _string(json, 'status', 'announcement');
    if (!const {
      'DRAFT',
      'PENDING_APPROVAL',
      'ACTIVE',
      'RETIRED',
    }.contains(status)) {
      throw FormatException('Unknown announcement status: $status');
    }
    final rawAttachments = json['attachments'];
    if (rawAttachments != null && rawAttachments is! List) {
      throw const FormatException('Invalid "attachments" in announcement.');
    }
    final attachmentRows = rawAttachments is List ? rawAttachments : const [];
    final rawAttachmentUrls = json['attachmentUrls'];
    if (rawAttachmentUrls is! List ||
        rawAttachmentUrls.any((item) => item is! String)) {
      throw const FormatException('Invalid "attachmentUrls" in announcement.');
    }

    return SocietyAdminAnnouncement(
      id: _string(json, 'id', 'announcement'),
      type: type,
      brief: _string(json, 'brief', 'announcement'),
      detail: _optionalString(json, 'detail', 'announcement'),
      recipients: _string(json, 'recipients', 'announcement'),
      includeManagers: _bool(json, 'includeManagers', 'announcement'),
      replyToEmail: _optionalString(json, 'replyToEmail', 'announcement'),
      expiresAt: _optionalDate(json, 'expiresAt', 'announcement'),
      scheduledAt: _optionalDate(json, 'scheduledAt', 'announcement'),
      attachments: attachmentRows
          .map(AnnouncementAttachment.fromJson)
          .toList(growable: false),
      attachmentUrls: rawAttachmentUrls.cast<String>(),
      status: status,
      createdByName: _string(json, 'createdByName', 'announcement'),
      approvedByName: _optionalString(json, 'approvedByName', 'announcement'),
      postedAt: _optionalDate(json, 'postedAt', 'announcement'),
      retiredAt: _optionalDate(json, 'retiredAt', 'announcement'),
      rejectionNote: _optionalString(json, 'rejectionNote', 'announcement'),
      createdAt: _date(json, 'createdAt', 'announcement'),
      updatedAt: _date(json, 'updatedAt', 'announcement'),
    );
  }
}

class SocietyAdminAnnouncementsData {
  const SocietyAdminAnnouncementsData({required this.announcements});

  final List<SocietyAdminAnnouncement> announcements;

  List<SocietyAdminAnnouncement> forStatus(String status) => announcements
      .where((announcement) => announcement.status == status)
      .toList(growable: false);
}

Map<String, dynamic> _object(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _string(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Invalid "$key" in $context; expected a string.');
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException(
    'Invalid "$key" in $context; expected a string or null.',
  );
}

bool _bool(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

DateTime _date(Map<String, dynamic> json, String key, String context) {
  final value = DateTime.tryParse(_string(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}

DateTime? _optionalDate(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = _optionalString(json, key, context);
  if (value == null) return null;
  final date = DateTime.tryParse(value);
  if (date == null) throw FormatException('Invalid "$key" in $context.');
  return date;
}
