import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/home_selection/data/resident_units_repository.dart';

void main() {
  group('ResidentUnitsRepository', () {
    test('loads the resident assigned units and active unit', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/me/units');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(
          jsonEncode([
            {
              'unitId': 'unit-1',
              'unitLabel': 'A-101',
              'blockName': 'Wing A',
              'societyName': 'Jinanam Residency',
              'societyId': 'society-1',
              'unitCategory': 'FLAT',
              'membershipType': 'OWNER',
              'organizationLogoUrl': null,
              'organizationName': 'Jinanam',
            },
            {
              'unitId': 'unit-2',
              'unitLabel': 'B-204',
              'blockName': 'Wing B',
              'societyName': 'Jinanam Residency',
              'societyId': 'society-1',
              'unitCategory': 'FLAT',
              'membershipType': 'TENANT',
              'organizationLogoUrl': null,
              'organizationName': 'Jinanam',
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client, _SessionStore(_session()));

      final result = await repository.loadMyUnits();

      expect(result.activeUnitId, 'unit-1');
      expect(result.units, hasLength(2));
      expect(result.units.last.title, 'Wing B · Unit B-204');
      expect(result.units.last.membershipType, 'TENANT');
    });

    test('switches unit and securely saves the scoped session', () async {
      final store = _SessionStore(_session());
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/me/switch-unit');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        expect(jsonDecode(request.body), {'unitId': 'unit-2'});
        return http.Response(
          jsonEncode({
            'accessToken': 'unit-2-token',
            'refreshToken': 'unit-2-refresh',
            'profile': {
              'key': 'resident:unit-2',
              'role': 'RESIDENT',
              'label': 'B-204',
              'sublabel': 'Resident · TENANT',
              'societyId': 'society-1',
              'unitId': 'unit-2',
            },
            'requiresPasswordChange': false,
            'unit': {'unitId': 'unit-2'},
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client, store);

      final switchedSession = await repository.switchUnit('unit-2');

      expect(switchedSession.accessToken, 'unit-2-token');
      expect(switchedSession.profile.unitId, 'unit-2');
      expect((await store.read())?.accessToken, 'unit-2-token');
    });

    test('rejects non-resident sessions without making API requests', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = ResidentUnitsRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyUnits(),
        throwsA(
          isA<ResidentUnitsException>().having(
            (error) => error.message,
            'message',
            'Unit switching is available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });
  });
}

ResidentUnitsRepository _repository(
  http.Client client,
  _SessionStore sessionStore,
) =>
    ResidentUnitsRepository(
      client: client,
      sessionStore: sessionStore,
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

AuthSession _session({String role = 'RESIDENT'}) => AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'resident:unit-1',
        role: role,
        label: 'A-101',
        sublabel: 'Resident · OWNER',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

class _SessionStore implements AuthSessionStore {
  _SessionStore(this.session);

  AuthSession session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {
    this.session = session;
  }
}
