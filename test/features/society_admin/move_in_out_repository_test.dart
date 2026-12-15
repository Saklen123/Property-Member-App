import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/gatekeeper/data/society_admin_gatekeeper_repository.dart';

void main() {
  test('loads move-in and move-out records for Society Admin', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      paths.add(request.url.path);
      if (request.url.path.endsWith('/move-in')) {
        expect(request.url.queryParameters['pendingOnly'], 'false');
        return http.Response(jsonEncode([_moveInJson]), 200);
      }
      if (request.url.path.endsWith('/move-out')) {
        return http.Response(jsonEncode([_moveOutJson]), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminGatekeeperRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadMoveInOut();

    expect(paths.toSet(), {
      '/api/gatekeeper/move-in',
      '/api/gatekeeper/move-out',
    });
    expect(data.moveIns.single.name, 'Anita Rao');
    expect(data.moveOuts.single.unitLabel, 'A · 101');
  });
}

const _moveInJson = {
  'id': 'move-in-1',
  'name': 'Anita Rao',
  'blockName': 'A',
  'unitNumber': '101',
  'moveInDate': '2026-12-01',
  'approved': true,
  'trackerStatus': 'APPROVED',
  'scheduledMoveInAt': null,
  'finalVerifiedAt': null,
};

const _moveOutJson = {
  'unitId': 'unit-1',
  'unitLabel': 'A · 101',
  'primaryContactName': 'Anita Rao',
  'billToPartyName': 'Anita Rao',
  'hasDues': false,
  'allowed': true,
  'allowedAt': '2026-12-01T10:00:00.000Z',
  'movedOutAt': null,
  'nocStatus': 'APPROVED',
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
