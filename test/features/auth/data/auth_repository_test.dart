import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('AuthRepository', () {
    test('logs in, includes guard profiles, and normalizes email', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'preSessionToken': 'pre-session',
            'profiles': [
              {
                'key': 'resident:unit-1',
                'role': 'RESIDENT',
                'label': 'A-101',
                'sublabel': 'Resident (owner)',
                'orgId': 'org-1',
                'societyId': 'society-1',
                'unitId': 'unit-1',
                'gateId': null,
              },
              {
                'key': 'guard:society-1',
                'role': 'GUARD',
                'label': 'Society',
                'sublabel': 'Guard (impersonated)',
                'orgId': 'org-1',
                'societyId': 'society-1',
                'unitId': null,
                'gateId': null,
                'hasSecurityAccess': true,
                'hasAdminAccess': true,
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = AuthRepository(
        client: client,
        sessionStore: _MemorySessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api/'),
      );

      final challenge = await repository.login(
        email: ' Resident@Example.com ',
        password: 'password123',
      );

      expect(request.method, 'POST');
      expect(request.url.path, '/api/auth/login');
      expect(jsonDecode(request.body), {
        'email': 'resident@example.com',
        'password': 'password123',
      });
      expect(challenge.preSessionToken, 'pre-session');
      expect(challenge.profiles, hasLength(2));
      expect(challenge.profiles[0].family, AuthRoleFamily.resident);
      expect(challenge.profiles[1].family, AuthRoleFamily.security);
      client.close();
    });

    test('selects a profile and securely saves the returned session', () async {
      final store = _MemorySessionStore();
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'accessToken': 'access-token',
            'refreshToken': 'refresh-token',
            'profile': {
              'key': 'admin:society-1',
              'role': 'SOCIETY_ADMIN',
              'label': 'JiNANAM Residency',
              'sublabel': 'Society Admin',
              'orgId': 'org-1',
              'societyId': 'society-1',
              'unitId': null,
              'gateId': null,
            },
            'requiresPasswordChange': false,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = AuthRepository(
        client: client,
        sessionStore: store,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );
      const profile = AuthProfile(
        key: 'admin:society-1',
        role: 'SOCIETY_ADMIN',
        label: 'JiNANAM Residency',
        sublabel: 'Society Admin',
      );

      final session = await repository.selectProfile(
        challenge: const LoginChallenge(
          preSessionToken: 'pre-session',
          profiles: [profile],
        ),
        profile: profile,
      );

      expect(request.url.path, '/api/auth/select-profile');
      expect(jsonDecode(request.body), {
        'preSessionToken': 'pre-session',
        'profileKey': 'admin:society-1',
      });
      expect(session.accessToken, 'access-token');
      expect(session.profile.family, AuthRoleFamily.admin);
      expect(store.session, session);
      client.close();
    });

    test('requests and completes a password reset with a normalized email',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((incoming) async {
        requests.add(incoming);
        return http.Response(
          jsonEncode({'message': 'Password reset request accepted.'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = AuthRepository(
        client: client,
        sessionStore: _MemorySessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await repository.requestPasswordReset(' Resident@Example.com ');
      await repository.resetPassword(
        email: ' Resident@Example.com ',
        code: '123456',
        newPassword: 'new-password',
      );

      expect(requests.map((request) => request.url.path), [
        '/api/auth/forgot-password',
        '/api/auth/reset-password',
      ]);
      expect(jsonDecode(requests.first.body), {
        'email': 'resident@example.com',
      });
      expect(jsonDecode(requests.last.body), {
        'email': 'resident@example.com',
        'code': '123456',
        'newPassword': 'new-password',
      });
      client.close();
    });

    test('changes the authenticated password with the current bearer token',
        () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response('', 204);
      });
      final repository = AuthRepository(
        client: client,
        sessionStore: _MemorySessionStore()..session = _session(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await repository.changePassword(
        currentPassword: 'current-password',
        newPassword: 'new-password',
      );

      expect(request.method, 'PUT');
      expect(request.url.path, '/api/auth/change-password');
      expect(request.headers['Authorization'], 'Bearer access-token');
      expect(jsonDecode(request.body), {
        'oldPassword': 'current-password',
        'newPassword': 'new-password',
      });
      client.close();
    });

    test('surfaces incorrect current-password errors', () async {
      final client = MockClient((_) async => http.Response(
            jsonEncode({'message': 'Current password is incorrect'}),
            401,
            headers: {'content-type': 'application/json'},
          ));
      final repository = AuthRepository(
        client: client,
        sessionStore: _MemorySessionStore()..session = _session(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.changePassword(
          currentPassword: 'wrong-password',
          newPassword: 'new-password',
        ),
        throwsA(
          isA<AuthException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having(
                (error) => error.message,
                'message',
                'Current password is incorrect',
              ),
        ),
      );
      client.close();
    });

    test('deactivates the current membership using the saved bearer token',
        () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response('', 204);
      });
      final repository = AuthRepository(
        client: client,
        sessionStore: _MemorySessionStore()..session = _session(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await repository.deactivateCurrentResidentMembership();

      expect(request.method, 'POST');
      expect(request.url.path, '/api/me/deactivate');
      expect(request.headers['Authorization'], 'Bearer access-token');
      client.close();
    });

    test('surfaces API authentication errors', () async {
      final client = MockClient((_) async => http.Response(
            jsonEncode({
              'message': 'Invalid credentials',
              'statusCode': 401,
            }),
            401,
            headers: {'content-type': 'application/json'},
          ));
      final repository = AuthRepository(
        client: client,
        sessionStore: _MemorySessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.login(email: 'bad@example.com', password: 'wrongpass'),
        throwsA(
          isA<AuthException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having(
                  (error) => error.message, 'message', 'Invalid credentials'),
        ),
      );
      client.close();
    });
  });
}

AuthSession _session() => const AuthSession(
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
  AuthSession? session;

  @override
  Future<void> save(AuthSession value) async {
    session = value;
  }

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {
    session = null;
  }
}
