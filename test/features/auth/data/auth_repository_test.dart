import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('AuthRepository', () {
    test('logs in, filters security profiles, and normalizes email', () async {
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
      expect(challenge.profiles, hasLength(1));
      expect(challenge.profiles.single.family, AuthRoleFamily.resident);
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
