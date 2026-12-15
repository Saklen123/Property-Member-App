import '../../data/society_admin_api.dart';
import 'society_admin_announcement_models.dart';

class SocietyAdminAnnouncementRepository {
  SocietyAdminAnnouncementRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAdminAnnouncementsData> loadAnnouncements() async {
    const statuses = [
      'DRAFT',
      'PENDING_APPROVAL',
      'ACTIVE',
      'RETIRED',
    ];
    final results = await Future.wait(
      statuses.map(_loadStatus),
    );
    return SocietyAdminAnnouncementsData(
      announcements: List.unmodifiable(results.expand((items) => items)),
    );
  }

  Future<SocietyAdminAnnouncement> createAnnouncement({
    required String type,
    required String brief,
    required String recipients,
    required bool includeManagers,
    String? detail,
    String? replyToEmail,
    DateTime? expiresAt,
  }) async {
    return _parseAnnouncement(
      await _api.post('announcements', {
        'type': type,
        'brief': brief,
        'recipients': recipients,
        'includeManagers': includeManagers,
        if (detail != null && detail.isNotEmpty) 'detail': detail,
        if (replyToEmail != null && replyToEmail.isNotEmpty)
          'replyToEmail': replyToEmail,
        if (expiresAt != null) 'expiresAt': expiresAt.toUtc().toIso8601String(),
      }),
    );
  }

  Future<SocietyAdminAnnouncement> updateAnnouncement({
    required String id,
    required String type,
    required String brief,
    required String recipients,
    required bool includeManagers,
    String? detail,
    String? replyToEmail,
    DateTime? expiresAt,
  }) async {
    return _parseAnnouncement(
      await _api.patch('announcements/${Uri.encodeComponent(id)}', {
        'type': type,
        'brief': brief,
        'recipients': recipients,
        'includeManagers': includeManagers,
        'detail': detail ?? '',
        'replyToEmail': replyToEmail,
        'expiresAt': expiresAt?.toUtc().toIso8601String(),
      }),
    );
  }

  Future<void> sendForApproval(String id) async {
    await _api.post(
      'announcements/${Uri.encodeComponent(id)}/send-for-approval',
      const {},
    );
  }

  Future<List<SocietyAdminAnnouncement>> _loadStatus(String status) async {
    final decoded = await _api.get('announcements?status=$status');
    if (decoded is! List) {
      throw SocietyAdminApiException(
        'The server returned invalid $status announcements data.',
      );
    }

    final announcements = <SocietyAdminAnnouncement>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        announcements.add(
          SocietyAdminAnnouncement.fromJson(decoded[index]),
        );
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid $status announcement at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(announcements);
  }

  SocietyAdminAnnouncement _parseAnnouncement(Object? value) {
    try {
      return SocietyAdminAnnouncement.fromJson(value);
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid announcement response: ${error.message}',
      );
    }
  }
}
