import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/gatekeeper/data/society_admin_gatekeeper_repository.dart';

void main() {
  group('SocietyAdminGatekeeperRepository', () {
    test('loads gate records through read-only endpoints', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/gatekeeper/visitors/checked-in' => [
              {
                'id': 'visitor-1',
                'unitId': 'unit-1',
                'unitLabel': 'A-101',
                'gateId': 'gate-1',
                'entryReasonId': 'reason-1',
                'entryReasonName': 'Guest',
                'purpose': 'Delivery (Grocery)',
                'subPurpose': 'Blinkit',
                'visitorCode': null,
                'name': 'Visitor Name',
                'mobileNumber': '1234567890',
                'vehicleNumber': 'ABC-123',
                'note': null,
                'idProof': null,
                'photoUrl': null,
                'markedAsRegular': false,
                'status': 'CHECKED_IN',
                'checkedInAt': '2026-12-01T10:00:00.000Z',
                'checkedOutAt': null,
                'overdue': false,
              },
            ],
          '/api/gatekeeper/visitors/checked-out' => <Object?>[],
          '/api/gatekeeper/move-in' => <Object?>[],
          '/api/gatekeeper/move-out' => <Object?>[],
          '/api/gatekeeper/incidents' => [
              {
                'id': 'incident-1',
                'categoryId': 'category-1',
                'gateId': 'gate-1',
                'description': 'Light out near entrance',
                'raisedByUserId': 'user-1',
                'latitude': null,
                'longitude': null,
                'photoUrls': <String>[],
                'occurredAt': '2026-12-01T09:00:00.000Z',
              },
            ],
          '/api/gatekeeper/patrol/report' => [
              {
                'checkpointId': 'checkpoint-1',
                'checkpointName': 'Main entrance',
                'date': '2026-12-01',
                'scannedAt': '2026-12-01T08:00:00.000Z',
                'guardName': 'Guard One',
                'locationMismatch': false,
                'scanCount': 2,
              },
              {
                'checkpointId': 'checkpoint-2',
                'checkpointName': 'Rear entrance',
                'date': '2026-12-01',
                'scannedAt': null,
                'guardName': null,
                'locationMismatch': null,
                'scanCount': 0,
              },
            ],
          '/api/gatekeeper/usage-summary' => {
              'visitorsToday': 12,
              'visitorsStillInside': 3,
              'parcelsToday': 4,
              'staffStillInside': 2,
              'panicAlertsLastWeek': 0,
              'dailyVisitorIn': [
                {
                  'date': '2026-12-01',
                  'count': 12,
                  'averageCount': 9,
                },
              ],
              'dailyStaffIn': <Object?>[],
            },
          '/api/gatekeeper/usage-summary/wrong-visitor-entries' => {
              'wrongUnitCount': 2,
              'noEntryAtGateCount': 1,
              'total': 3,
            },
          '/api/gatekeeper/usage-summary/stay-duration' => [
              {
                'entryReasonId': 'reason-1',
                'entryReasonName': 'Guest',
                'configuredMinutes': 60,
                'averageActualMinutes': 47.5,
                'sampleSize': 8,
              },
            ],
          _ => <String, Object?>{'message': 'Unexpected endpoint'},
        };
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = SocietyAdminGatekeeperRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final overview = await repository.loadOverview(
        from: '2026-12-01',
        to: '2026-12-01',
      );

      expect(overview.checkedInVisitors.single.name, 'Visitor Name');
      expect(
        overview.checkedInVisitors.single.purpose,
        'Delivery (Grocery)',
      );
      expect(overview.checkedInVisitors.single.subPurpose, 'Blinkit');
      expect(overview.incidents.single.description, 'Light out near entrance');
      expect(overview.patrolReports, hasLength(2));
      expect(overview.patrolReports.first.guardName, 'Guard One');
      expect(overview.patrolReports.first.scanCount, 2);
      expect(overview.patrolReports.last.scannedAt, isNull);
      expect(overview.patrolReports.last.locationMismatch, isNull);
      expect(overview.usage.visitorsStillInside, 3);
      expect(overview.wrongVisitorEntries?.total, 3);
      expect(overview.stayDurations.single.averageActualMinutes, 47.5);
      expect(requests, hasLength(9));
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      expect(
        requests.every(
          (request) =>
              request.headers['authorization'] == 'Bearer access-token',
        ),
        isTrue,
      );
      for (final request in requests.where(
        (item) =>
            item.url.path == '/api/gatekeeper/patrol/report' ||
            item.url.path == '/api/gatekeeper/usage-summary',
      )) {
        expect(request.url.queryParameters['from'], '2026-12-01');
        expect(request.url.queryParameters['to'], '2026-12-01');
      }
    });

    test('loads patrol scan details for a selected day', () async {
      String? requestedPath;
      final client = MockClient((request) async {
        requestedPath = request.url.path;
        return http.Response(
          jsonEncode([
            {
              'id': 'scan-1',
              'checkpointId': 'checkpoint-1',
              'checkpointName': 'Main entrance',
              'guardName': 'Guard One',
              'scannedAt': '2026-12-01T08:00:00.000Z',
              'locationMismatch': false,
              'scanLatitude': 19.076,
              'scanLongitude': 72.8777,
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = SocietyAdminGatekeeperRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final scans = await repository.loadPatrolDayDetails('2026-12-01');

      expect(requestedPath, '/api/gatekeeper/patrol/report/2026-12-01');
      expect(scans.single.checkpointName, 'Main entrance');
      expect(scans.single.scanLatitude, 19.076);
    });

    test('loads recent patrol scans using a read-only endpoint', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode([
            {
              'id': 'scan-1',
              'checkpointId': 'checkpoint-1',
              'checkpointName': 'Main entrance',
              'guardName': 'Guard One',
              'scannedAt': '2026-12-01T08:00:00.000Z',
              'locationMismatch': false,
              'scanLatitude': null,
              'scanLongitude': null,
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = SocietyAdminGatekeeperRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final scans = await repository.loadRecentPatrolScans();

      expect(captured.method, 'GET');
      expect(captured.url.path, '/api/gatekeeper/patrol/scans/recent');
      expect(captured.url.queryParameters, {'hours': '12'});
      expect(scans.single.checkpointName, 'Main entrance');
    });

    test('rejects non-Society Admin sessions before making a request',
        () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = SocietyAdminGatekeeperRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_residentSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      await expectLater(
        repository.loadOverview(from: '2026-12-01', to: '2026-12-01'),
        throwsA(isA<SocietyAdminApiException>()),
      );
      expect(requestCount, 0);
    });

    test('visitor-entry-only access fetches only visitor records', () async {
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add(request.url.path);
        return http.Response(
          jsonEncode(
            request.url.path.endsWith('checked-in')
                ? [
                    {
                      'id': 'visitor-1',
                      'unitLabel': 'A-101',
                      'entryReasonName': 'Guest',
                      'purpose': 'Delivery',
                      'subPurpose': null,
                      'name': 'Visitor Name',
                      'mobileNumber': '1234567890',
                      'vehicleNumber': null,
                      'status': 'CHECKED_IN',
                      'checkedInAt': '2026-12-01T10:00:00.000Z',
                      'checkedOutAt': null,
                      'overdue': false,
                    },
                  ]
                : <Object?>[],
          ),
          200,
        );
      });
      addTearDown(client.close);
      final repository = SocietyAdminGatekeeperRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_moderatorSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final overview = await repository.loadOverview(
        from: '2026-12-01',
        to: '2026-12-01',
        visitorsOnly: true,
      );

      expect(overview.checkedInVisitors.single.name, 'Visitor Name');
      expect(overview.moveIns, isEmpty);
      expect(overview.incidents, isEmpty);
      expect(
        requests,
        unorderedEquals([
          '/api/gatekeeper/visitors/checked-in',
          '/api/gatekeeper/visitors/checked-out',
        ]),
      );
    });

    test('missing tab API is marked unavailable without blocking other tabs',
        () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/visitors/checked-out')) {
          return http.Response('Not Found', 404);
        }
        final payload = switch (request.url.path) {
          '/api/gatekeeper/visitors/checked-in' => [
              {
                'id': 'visitor-1',
                'unitLabel': 'A-101',
                'entryReasonName': 'Guest',
                'purpose': 'Guest',
                'subPurpose': null,
                'name': 'Visitor Name',
                'mobileNumber': '1234567890',
                'vehicleNumber': null,
                'status': 'CHECKED_IN',
                'checkedInAt': '2026-12-01T10:00:00.000Z',
                'checkedOutAt': null,
                'overdue': false,
              },
            ],
          '/api/gatekeeper/usage-summary' => {
              'visitorsToday': 0,
              'visitorsStillInside': 0,
              'parcelsToday': 0,
              'staffStillInside': 0,
              'panicAlertsLastWeek': 0,
              'dailyVisitorIn': <Object?>[],
              'dailyStaffIn': <Object?>[],
            },
          '/api/gatekeeper/usage-summary/wrong-visitor-entries' => {
              'wrongUnitCount': 0,
              'noEntryAtGateCount': 0,
              'total': 0,
            },
          _ => <Object?>[],
        };
        return http.Response(jsonEncode(payload), 200);
      });
      addTearDown(client.close);
      final repository = SocietyAdminGatekeeperRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );
      addTearDown(repository.close);

      final overview = await repository.loadOverview(
        from: '2026-12-01',
        to: '2026-12-01',
      );

      expect(overview.checkedInVisitors, hasLength(1));
      expect(overview.checkedOutVisitors, isEmpty);
      expect(
        overview.unavailableServices,
        contains('visitors.checked-out'),
      );
      expect(overview.unavailableServices, isNot(contains('incidents')));
    });
  });
}

AuthSession _societyAdminSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'admin:society-1',
        role: 'SOCIETY_ADMIN',
        label: 'Society Admin',
        sublabel: 'Admin',
      ),
      requiresPasswordChange: false,
    );

AuthSession _residentSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'resident:unit-1',
        role: 'RESIDENT',
        label: 'Resident',
        sublabel: 'A-101',
      ),
      requiresPasswordChange: false,
    );

AuthSession _moderatorSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'staff:1',
        role: 'MODERATOR',
        label: 'Office Staff',
        sublabel: 'Coordinator',
        hasAdminAccess: true,
      ),
      requiresPasswordChange: false,
    );

class _MemorySessionStore implements AuthSessionStore {
  const _MemorySessionStore(this.session);

  final AuthSession session;

  @override
  Future<void> save(AuthSession value) async {}

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}
}
