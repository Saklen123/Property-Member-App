import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/data/units_users_repository.dart';

void main() {
  group('SocietyAdminUnitsUsersRepository', () {
    test('loads records and sends add/edit requests to the admin endpoints',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/units' when request.method == 'GET' => [
              {
                'id': 'unit-1',
                'blockId': 'block-1',
                'blockName': 'A Wing',
                'number': 'A-101',
                'floor': 1,
                'areaSqft': 650,
                'unitType': '2 BHK',
                'unitCategory': 'FLAT',
                'owners': [],
              },
            ],
          '/api/blocks' => [
              {'id': 'block-1', 'name': 'A Wing'},
            ],
          '/api/residents' when request.method == 'GET' => [
              {
                'membershipId': 'membership-1',
                'userId': 'user-1',
                'name': 'Test Resident',
                'email': 'resident@example.com',
                'phone': null,
                'unitNumber': 'A-101',
                'blockName': 'A Wing',
                'type': 'OWNER',
                'approval': 'APPROVED',
                'intercom': null,
                'designation': null,
                'isCommittee': false,
              },
            ],
          _ => <String, Object?>{'ok': true},
        };
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = SocietyAdminUnitsUsersRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_societyAdminSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );

      final units = await repository.loadUnits();
      final blocks = await repository.loadBlocks();
      final residents = await repository.loadResidents('APPROVED');
      await repository.createUnit(
        blockId: 'block-1',
        number: 'A-102',
        unitCategory: 'FLAT',
      );
      await repository.createResident(
        name: 'New Resident',
        email: 'new@example.com',
        unitId: 'unit-1',
        type: 'TENANT',
      );
      await repository.updateUnit(
        id: 'unit-1',
        number: 'A-101',
        floor: null,
        areaSqft: null,
        unitType: null,
      );
      await repository.updateResident(
        membershipId: 'membership-1',
        name: 'Test Resident',
        email: 'resident@example.com',
        type: 'OWNER',
        phone: null,
        intercom: null,
      );

      expect(units.single.label, 'A Wing · A-101');
      expect(blocks.single.name, 'A Wing');
      expect(residents.single.name, 'Test Resident');
      expect(requests, hasLength(7));
      for (final request in requests) {
        expect(request.headers['authorization'], 'Bearer access-token');
      }
      expect(
        requests.where((request) => request.method == 'POST').map(
              (request) => request.url.path,
            ),
        containsAll(['/api/units', '/api/residents']),
      );
      final unitUpdate = requests.firstWhere(
        (request) =>
            request.method == 'PATCH' &&
            request.url.path == '/api/units/unit-1',
      );
      expect(jsonDecode(unitUpdate.body), {
        'number': 'A-101',
        'floor': null,
        'areaSqft': null,
        'unitType': null,
      });
      final residentUpdate = requests.firstWhere(
        (request) =>
            request.method == 'PATCH' &&
            request.url.path == '/api/residents/membership-1',
      );
      expect(jsonDecode(residentUpdate.body), {
        'name': 'Test Resident',
        'email': 'resident@example.com',
        'type': 'OWNER',
        'phone': null,
        'intercom': null,
      });
      repository.close();
    });

    test('rejects non-Society Admin sessions before making a request',
        () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = SocietyAdminUnitsUsersRepository(
        api: SocietyAdminApi(
          client: client,
          sessionStore: _MemorySessionStore(_residentSession()),
          baseUrl: Uri.parse('https://api.example.test/api'),
        ),
      );

      await expectLater(
        repository.loadUnits(),
        throwsA(isA<SocietyAdminApiException>()),
      );
      expect(requestCount, 0);
      repository.close();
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
