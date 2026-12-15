import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/profile/data/society_admin_project_repository.dart';

void main() {
  group('SocietyAdminProjectRepository', () {
    test('loads Society Admin profiles and excludes other profile types',
        () async {
      late http.Request request;
      final store = _MemorySessionStore(_session());
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode([
            _profile('society:society-1', 'SOCIETY_ADMIN', 'Project One'),
            _profile('society:society-2', 'SOCIETY_ADMIN', 'Project Two'),
            _profile('resident:unit-1', 'RESIDENT', 'A-101'),
            _profile('guard:society-1', 'GUARD', 'Project One'),
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = SocietyAdminApi(
        client: client,
        sessionStore: store,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );
      final repository = SocietyAdminProjectRepository(
        api: api,
        sessionStore: store,
      );

      final projects = await repository.loadProjects();

      expect(request.method, 'GET');
      expect(request.url.path, '/api/auth/profiles');
      expect(request.headers['Authorization'], 'Bearer access-token');
      expect(projects.activeProfile.key, 'society:society-1');
      expect(projects.profiles.map((profile) => profile.key), [
        'society:society-1',
        'society:society-2',
      ]);
      client.close();
    });

    test('switches projects and saves the returned session', () async {
      late http.Request request;
      final store = _MemorySessionStore(_session());
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'accessToken': 'new-access-token',
            'refreshToken': 'new-refresh-token',
            'profile': _profile(
              'society:society-2',
              'SOCIETY_ADMIN',
              'Project Two',
            ),
            'requiresPasswordChange': false,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = SocietyAdminApi(
        client: client,
        sessionStore: store,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );
      final repository = SocietyAdminProjectRepository(
        api: api,
        sessionStore: store,
      );

      final session = await repository.switchProject(
        const AuthProfile(
          key: 'society:society-2',
          role: 'SOCIETY_ADMIN',
          label: 'Project Two',
          sublabel: 'Society Admin',
          orgId: 'org-1',
          societyId: 'society-2',
        ),
      );

      expect(request.method, 'POST');
      expect(request.url.path, '/api/auth/switch-profile');
      expect(request.headers['Authorization'], 'Bearer access-token');
      expect(jsonDecode(request.body), {'profileKey': 'society:society-2'});
      expect(session.accessToken, 'new-access-token');
      expect(session.profile.societyId, 'society-2');
      expect(store.session, session);
      client.close();
    });

    test('rejects switching to a non-Society Admin profile', () async {
      var requestCount = 0;
      final store = _MemorySessionStore(_session());
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      final api = SocietyAdminApi(
        client: client,
        sessionStore: store,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );
      final repository = SocietyAdminProjectRepository(
        api: api,
        sessionStore: store,
      );

      await expectLater(
        repository.switchProject(
          const AuthProfile(
            key: 'resident:unit-1',
            role: 'RESIDENT',
            label: 'A-101',
            sublabel: 'Resident',
          ),
        ),
        throwsA(isA<SocietyAdminApiException>()),
      );

      expect(requestCount, 0);
      client.close();
    });
  });
}

Map<String, Object?> _profile(String key, String role, String label) => {
      'key': key,
      'role': role,
      'label': label,
      'sublabel': role == 'SOCIETY_ADMIN' ? 'Society Admin' : role,
      'orgId': 'org-1',
      'societyId': role == 'SOCIETY_ADMIN' ? key.split(':').last : null,
      'unitId': role == 'RESIDENT' ? 'unit-1' : null,
      'gateId': null,
    };

AuthSession _session() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'society:society-1',
        role: 'SOCIETY_ADMIN',
        label: 'Project One',
        sublabel: 'Society Admin',
        orgId: 'org-1',
        societyId: 'society-1',
      ),
      requiresPasswordChange: false,
    );

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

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
