import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/guard/data/guard_repository.dart';

void main() {
  test('loads approved move requests and posts guard gate actions', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.method == 'GET') {
        return http.Response(jsonEncode([_moveRequest]), 200);
      }
      return http.Response('{}', 200);
    });
    addTearDown(client.close);
    final repository = GuardRepository(
      client: client,
      sessionStore: _SessionStore(),
      shiftStore: _ShiftStore(),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );
    addTearDown(repository.close);

    final moveRequests = await repository.loadMoveInOutRequests();
    expect(moveRequests.single.name, 'Anita Rao');
    await repository.startMoveInOutGateAction('move-in-1');
    await repository.completeMoveInOutGateAction('move-in-1');

    expect(
      requests.map((request) => '${request.method} ${request.url.path}'),
      [
        'GET /api/gatekeeper/guard/move-in-out',
        'POST /api/gatekeeper/move-in/move-in-1/gate-start',
        'POST /api/gatekeeper/move-in/move-in-1/gate-complete',
      ],
    );
    expect(
      requests.every(
        (request) =>
            request.headers['Authorization'] == 'Bearer guard-access-token' &&
            request.headers['X-Guard-Token'] == 'shift-token' &&
            request.headers['X-Guard-Staff-Id'] == 'staff-1',
      ),
      isTrue,
    );
  });
}

const _moveRequest = {
  'id': 'move-in-1',
  'name': 'Anita Rao',
  'phone': '1234567890',
  'blockName': 'A',
  'unitNumber': '101',
  'ownerOrTenant': 'OWNER',
  'moveInDate': '2026-12-01',
  'moveTime': null,
  'requestType': 'IN',
  'trackerStatus': 'APPROVED',
  'scheduledMoveInAt': '2026-12-01T10:00:00.000Z',
  'gateActionStatus': 'PENDING',
};

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'guard-access-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'guard-profile',
          role: 'GUARD',
          label: 'Security',
          sublabel: 'Guard',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}

class _ShiftStore implements GuardShiftStore {
  @override
  Future<GuardShiftSession?> read() async => const GuardShiftSession(
        token: 'shift-token',
        staffId: 'staff-1',
        name: 'Guard',
        designation: null,
        department: null,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(GuardShiftSession session) async {}

  @override
  Future<void> setGateId(String gateId) async {}
}
