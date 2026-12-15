import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/announcements/data/announcement_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('AnnouncementRepository', () {
    test('loads and parses resident announcements including legacy files',
        () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/announcements/resident');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return _jsonResponse(
          [
            _announcementJson(
              attachments: [],
              attachmentUrls: ['https://files.example.com/notice.pdf'],
            ),
          ],
        );
      });
      addTearDown(client.close);
      final repository = AnnouncementRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final announcements = await repository.loadResidentAnnouncements();

      expect(announcements.single.brief, 'Water tank cleaning');
      expect(announcements.single.status, 'ACTIVE');
      expect(
        announcements.single.allAttachments.single.originalName,
        'notice.pdf',
      );
      expect(
        announcements.single.allAttachments.single.mimeType,
        'application/pdf',
      );
    });

    test('loads a resident announcement by ID', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/announcements/resident/announcement-1');
        return _jsonResponse(_announcementJson());
      });
      addTearDown(client.close);
      final repository = AnnouncementRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final announcement =
          await repository.loadResidentAnnouncement('announcement-1');

      expect(announcement.brief, 'Water tank cleaning');
      expect(announcement.detail, contains('Scheduled on'));
    });

    test('parses attachment file sizes serialized as numeric strings',
        () async {
      final client = MockClient((_) async {
        return _jsonResponse(
          [
            _announcementJson(
              attachments: [
                {
                  'url': 'https://files.example.com/notice.pdf',
                  'fileSize': '12345',
                },
              ],
            ),
          ],
        );
      });
      addTearDown(client.close);
      final repository = AnnouncementRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final announcements = await repository.loadResidentAnnouncements();

      expect(announcements.single.attachments.single.fileSize, 12345);
    });

    test('downloads attachments through the authenticated API proxy', () async {
      final client = MockClient((request) async {
        expect(
          request.url.path,
          '/api/announcements/announcement-1/attachments/0/download',
        );
        expect(request.url.queryParameters['inline'], 'true');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {
            'content-type': 'image/png',
            'x-file-name': 'notice.png',
          },
        );
      });
      addTearDown(client.close);
      final repository = AnnouncementRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final file = await repository.downloadAttachment(
        announcementId: 'announcement-1',
        index: 0,
        fallbackFileName: 'fallback.png',
      );

      expect(file.bytes, [1, 2, 3]);
      expect(file.contentType, 'image/png');
      expect(file.fileName, 'notice.png');
    });

    test('rejects non-resident sessions before making a request', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = AnnouncementRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadResidentAnnouncements(),
        throwsA(
          isA<AnnouncementException>().having(
            (error) => error.message,
            'message',
            'Announcements are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });
  });
}

Map<String, Object?> _announcementJson({
  List<Map<String, Object?>> attachments = const [],
  List<String> attachmentUrls = const [],
}) =>
    {
      'id': 'announcement-1',
      'type': 'GENERAL',
      'brief': 'Water tank cleaning',
      'detail': '<p>Scheduled on 20 Nov, 10 AM – 2 PM.</p>',
      'recipients': 'EVERYONE',
      'includeManagers': false,
      'replyToEmail': null,
      'expiresAt': '2026-12-01T12:00:00.000Z',
      'scheduledAt': null,
      'attachments': attachments,
      'attachmentUrls': attachmentUrls,
      'status': 'ACTIVE',
      'createdByUserId': 'user-1',
      'createdByName': 'Platform Super Admin',
      'approvedByUserId': null,
      'approvedByName': null,
      'approvedAt': null,
      'postedAt': '2026-11-20T04:30:00.000Z',
      'retiredAt': null,
      'rejectionNote': null,
      'createdAt': '2026-11-19T10:00:00.000Z',
      'updatedAt': '2026-11-20T04:30:00.000Z',
    };

http.Response _jsonResponse(Object body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

AuthSession _session({String role = 'RESIDENT'}) => AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'profile-1',
        role: role,
        label: 'Resident',
        sublabel: 'Flat A-101',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

class _SessionStore implements AuthSessionStore {
  _SessionStore(this.session);

  final AuthSession session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
