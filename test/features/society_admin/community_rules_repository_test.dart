import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/community_rules/data/society_admin_community_rules_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  test('downloads rule documents through the authenticated proxy', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(
        request.url.path,
        '/api/community-rules/rule-1/document',
      );
      expect(request.url.queryParameters['inline'], 'true');
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      return http.Response.bytes(
        [37, 80, 68, 70, 45],
        200,
        headers: {
          'content-type': 'application/pdf; charset=binary',
          'content-disposition': 'inline; filename="rules.pdf"',
        },
      );
    });
    addTearDown(client.close);
    final repository = SocietyAdminCommunityRulesRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final document = await repository.downloadRuleDocument(
      ruleId: 'rule-1',
      documentUrl: 'https://cdn.example.com/rules',
    );

    expect(document.fileName, 'rules.pdf');
    expect(document.contentType, 'application/pdf');
    expect(document.bytes, [37, 80, 68, 70, 45]);
  });

  test('loads rules and open and closed violations for Society Admin',
      () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      paths.add(request.url.path);
      if (request.url.path.endsWith('/community-rules/rules')) {
        return http.Response(jsonEncode([_rule]), 200);
      }
      if (request.url.path.endsWith('/violations/open')) {
        return http.Response(jsonEncode([_openViolation]), 200);
      }
      if (request.url.path.endsWith('/violations/closed')) {
        return http.Response(jsonEncode([]), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminCommunityRulesRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadData();

    expect(paths.toSet(), {
      '/api/community-rules/rules',
      '/api/community-rules/violations/open',
      '/api/community-rules/violations/closed',
    });
    expect(data.rules.single.title, 'Noise policy');
    expect(data.rules.single.status, 'ACTIVE');
    expect(data.violations.single.memberName, 'Resident One');
    expect(data.violations.single.unitLabel, 'A-101');
  });
}

const _rule = {
  'id': 'rule-1',
  'title': 'Noise policy',
  'description': 'Keep noise low at night.',
  'documentUrl': null,
  'fineAmount': 50000,
  'status': 'ACTIVE',
};

const _openViolation = {
  'id': 'violation-1',
  'ruleTitle': 'Noise policy',
  'unitLabel': 'A-101',
  'memberName': 'Resident One',
  'description': 'Loud music after quiet hours.',
  'status': 'OPEN',
  'fineAmount': 50000,
  'createdAt': '2026-12-01T10:00:00.000Z',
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
