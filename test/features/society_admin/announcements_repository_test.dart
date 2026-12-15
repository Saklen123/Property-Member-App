import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/announcements/data/society_admin_announcement_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  test('loads statuses and supports announcement add, view, edit, and submit',
      () async {
    final listStatuses = <String>{};
    final methods = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      methods.add(request.method);
      if (request.method == 'GET') {
        final status = request.url.queryParameters['status']!;
        listStatuses.add(status);
        final body = status == 'DRAFT' ? [_announcement] : <Object>[];
        return http.Response(jsonEncode(body), 200);
      }
      if (request.method == 'POST' &&
          request.url.path == '/api/announcements') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['brief'], 'Water shutdown');
        return http.Response(jsonEncode(_announcement), 201);
      }
      if (request.method == 'PATCH' &&
          request.url.path == '/api/announcements/announcement-1') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['brief'], 'Updated water shutdown');
        return http.Response(
          jsonEncode({
            ..._announcement,
            'brief': body['brief'],
          }),
          200,
        );
      }
      if (request.method == 'POST' &&
          request.url.path ==
              '/api/announcements/announcement-1/send-for-approval') {
        return http.Response(jsonEncode({'status': 'PENDING_APPROVAL'}), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminAnnouncementRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadAnnouncements();
    final created = await repository.createAnnouncement(
      type: 'GENERAL',
      brief: 'Water shutdown',
      recipients: 'EVERYONE',
      includeManagers: true,
      expiresAt: DateTime.utc(2026, 12, 31),
    );
    final updated = await repository.updateAnnouncement(
      id: 'announcement-1',
      type: 'GENERAL',
      brief: 'Updated water shutdown',
      recipients: 'EVERYONE',
      includeManagers: true,
      expiresAt: DateTime.utc(2026, 12, 31),
    );
    await repository.sendForApproval('announcement-1');

    expect(listStatuses, {
      'DRAFT',
      'PENDING_APPROVAL',
      'ACTIVE',
      'RETIRED',
    });
    expect(data.forStatus('DRAFT').single.brief, 'Water shutdown');
    expect(created.status, 'DRAFT');
    expect(updated.brief, 'Updated water shutdown');
    expect(methods, containsAll(['GET', 'POST', 'PATCH']));
  });
}

const _announcement = {
  'id': 'announcement-1',
  'type': 'GENERAL',
  'brief': 'Water shutdown',
  'detail': null,
  'recipients': 'EVERYONE',
  'includeManagers': true,
  'replyToEmail': null,
  'expiresAt': '2026-12-31T00:00:00.000Z',
  'scheduledAt': null,
  'attachments': [],
  'attachmentUrls': [],
  'status': 'DRAFT',
  'createdByName': 'Society Admin',
  'approvedByName': null,
  'postedAt': null,
  'retiredAt': null,
  'rejectionNote': null,
  'createdAt': '2026-12-01T10:00:00.000Z',
  'updatedAt': '2026-12-01T10:00:00.000Z',
};

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'society-admin-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'admin-profile',
          role: 'SOCIETY_ADMIN',
          label: 'Society Admin',
          sublabel: 'Society',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
