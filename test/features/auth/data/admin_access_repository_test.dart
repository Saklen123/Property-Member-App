import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/admin_access_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  test('loads the assigned admin modules from the authenticated profile',
      () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/auth/me');
      expect(request.headers['authorization'], 'Bearer admin-token');
      expect(request.headers['x-society-id'], 'society-1');
      return http.Response(
        jsonEncode({
          'role': 'MODERATOR',
          'hasAdminAccess': true,
          'assignedModules': ['helpdesk', 'income'],
        }),
        200,
      );
    });
    final repository = AdminAccessRepository(
      client: client,
      sessionStore: _MemorySessionStore(_moderatorSession()),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    expect(
      await repository.loadAssignedModules(),
      {'helpdesk', 'income'},
    );
  });

  test('does not trust an auth profile without Admin App Access', () async {
    var requestCount = 0;
    final client = MockClient((_) async {
      requestCount++;
      return http.Response('{}', 200);
    });
    final session = _moderatorSession(hasAdminAccess: false);
    final repository = AdminAccessRepository(
      client: client,
      sessionStore: _MemorySessionStore(session),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await expectLater(
      repository.loadAssignedModules(),
      throwsA(isA<AdminAccessException>()),
    );
    expect(requestCount, 0);
  });
}

AuthSession _moderatorSession({bool hasAdminAccess = true}) => AuthSession(
      accessToken: 'admin-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'staff-1',
        role: 'MODERATOR',
        label: 'Office Staff',
        sublabel: 'Coordinator',
        societyId: 'society-1',
        hasAdminAccess: hasAdminAccess,
      ),
      requiresPasswordChange: false,
    );

class _MemorySessionStore implements AuthSessionStore {
  const _MemorySessionStore(this.session);

  final AuthSession session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
