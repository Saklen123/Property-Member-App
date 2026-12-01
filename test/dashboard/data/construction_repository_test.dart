import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/dashboard/data/construction_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('ConstructionRepository', () {
    test('loads and parses construction data with resident authorization',
        () async {
      final sessionStore = _MemorySessionStore(_residentSession());
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/construction/blocks' => [
              {
                'id': 'block-1',
                'name': 'A Wing',
                'constructionStatus': 'UNDER_CONSTRUCTION',
              }
            ],
          '/api/construction/units' => [
              {
                'id': 'unit-1',
                'number': 'A-101',
                'blockId': 'block-1',
                'blockName': 'A Wing',
                'constructionStatus': 'COMPLETED',
                'floorId': 'floor-1',
                'isRefuge': false,
                'isDeleted': false,
              }
            ],
          '/api/construction/floors' => [
              {
                'id': 'floor-1',
                'blockId': 'block-1',
                'code': '01',
                'label': 'First Floor',
                'constructionStatus': 'COMPLETE',
                'sortOrder': 1,
                'isRefuge': false,
                'unitCount': 4,
                'constructionPercentage': 100,
              }
            ],
          '/api/construction/logs' => [
              {
                'id': 'log-1',
                'entityType': 'UNIT',
                'entityId': 'unit-1',
                'byName': 'Site Manager',
                'field': 'constructionStatus',
                'before': 'PENDING',
                'after': 'COMPLETED',
                'note': 'Work completed',
                'createdAt': '2025-01-02T03:04:00.000Z',
              }
            ],
          _ => throw StateError('Unexpected URL: ${request.url}'),
        };
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final overview = await repository.load();

      expect(requests, hasLength(4));
      expect(
        requests.map((request) => request.url.path),
        containsAll([
          '/api/construction/blocks',
          '/api/construction/units',
          '/api/construction/floors',
          '/api/construction/logs',
        ]),
      );
      for (final request in requests) {
        expect(request.headers['authorization'], 'Bearer access-token');
      }
      expect(overview.myUnitId, 'unit-1');
      expect(
          overview.blocks.single.status, ConstructionStatus.underConstruction);
      expect(overview.blocks.single.displayName, 'Wing A');
      expect(overview.units.single.number, 'A-101');
      expect(overview.floors.single.status, ConstructionStatus.completed);
      expect(overview.floors.single.percentage, 100);
      expect(overview.logs.single.title, 'Work completed');
      expect(overview.logs.single.actor, 'Site Manager');
      client.close();
    });

    test('does not request data for a non-resident session', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      final session = _residentSession();
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(
          AuthSession(
            accessToken: session.accessToken,
            refreshToken: session.refreshToken,
            profile: const AuthProfile(
              key: 'admin:society-1',
              role: 'SOCIETY_ADMIN',
              label: 'Society Admin',
              sublabel: 'Admin',
            ),
            requiresPasswordChange: false,
          ),
        ),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.load(),
        throwsA(isA<ConstructionException>()),
      );

      expect(requestCount, 0);
      client.close();
    });

    test('identifies the endpoint and field for malformed API data', () async {
      final client = MockClient((request) async {
        final payload = request.url.path == '/api/construction/units'
            ? [
                {
                  'id': 'unit-1',
                  'number': 'A-101',
                  'blockId': 'block-1',
                  'blockName': 'A Wing',
                  'constructionStatus': 'COMPLETED',
                  'floorId': null,
                  'isRefuge': false,
                }
              ]
            : <Object?>[];
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.load(),
        throwsA(
          isA<ConstructionException>().having(
            (error) => error.message,
            'message',
            contains(
              'Invalid construction/units response at item 1: '
              'Invalid "isDeleted" in construction unit',
            ),
          ),
        ),
      );
      client.close();
    });
  });
}

AuthSession _residentSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'resident:unit-1',
        role: 'RESIDENT',
        label: 'A-101',
        sublabel: 'Resident',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

  final AuthSession session;

  @override
  Future<void> save(AuthSession value) async {}

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}
}
