import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/staff_manager/data/staff_manager_repository.dart';

void main() {
  group('StaffManagerRepository', () {
    test('loads authenticated resident staff and parses assignments', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/me/staff-manager');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(
          jsonEncode([_staffJson()]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = StaffManagerRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final staff = await repository.loadMyStaff();

      expect(staff.single.id, 'staff-1');
      expect(staff.single.name, 'Ramesh Kumar');
      expect(staff.single.status, 'ACTIVE');
      expect(staff.single.unitLabel, 'Wing A-101');
      expect(staff.single.unitNumbers, ['A-101']);
      expect(staff.single.shiftNames, ['Morning']);
    });

    test('rejects non-resident sessions before making a request', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = StaffManagerRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyStaff(),
        throwsA(
          isA<StaffManagerException>().having(
            (error) => error.message,
            'message',
            'Staff Manager is available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('reports malformed records instead of returning partial data',
        () async {
      final client = MockClient((_) async => http.Response(
            jsonEncode([
              _staffJson(),
              {'id': 'incomplete'}
            ]),
            200,
          ));
      addTearDown(client.close);
      final repository = StaffManagerRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await expectLater(
        repository.loadMyStaff(),
        throwsA(
          isA<StaffManagerException>().having(
            (error) => error.message,
            'message',
            contains('Invalid staff response at item 2'),
          ),
        ),
      );
    });
  });
}

Map<String, Object?> _staffJson() => {
      'id': 'staff-1',
      'code': 'ST-101',
      'name': 'Ramesh Kumar',
      'designation': 'Housekeeping',
      'department': 'Housekeeping',
      'phone': '9876543210',
      'startDate': '2025-01-15T00:00:00.000Z',
      'category': 'RESIDENT_STAFF',
      'status': 'ACTIVE',
      'unitNumber': '101',
      'unitBlockName': 'Wing A',
      'unitNumbers': ['A-101'],
      'shiftNames': ['Morning'],
    };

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
