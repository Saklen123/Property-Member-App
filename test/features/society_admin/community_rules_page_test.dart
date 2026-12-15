import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/community_rules/data/society_admin_community_rules_repository.dart';
import 'package:jinanam_property_member/features/society_admin/community_rules/presentation/pages/society_admin_community_rules_page.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  testWidgets('opens long rule and violation descriptions in detail pages',
      (tester) async {
    final ruleDescription = List.filled(
      12,
      'This full rule description remains readable.',
    ).join(' ');
    final violationDescription = List.filled(
      12,
      'This full violation description remains readable.',
    ).join(' ');
    final client = MockClient((request) async {
      final response = switch (request.url.path) {
        '/api/community-rules/rules' => [
            {
              'id': 'rule-1',
              'title': 'Community rule',
              'description': ruleDescription,
              'documentUrl': null,
              'fineAmount': 50000,
              'status': 'ACTIVE',
            },
          ],
        '/api/community-rules/violations/open' => [
            {
              'id': 'violation-1',
              'ruleTitle': 'Community rule',
              'unitLabel': 'A-101',
              'memberName': 'Resident',
              'description': violationDescription,
              'status': 'OPEN',
              'fineAmount': 50000,
              'createdAt': '2026-12-01T10:00:00.000Z',
            },
          ],
        '/api/community-rules/violations/closed' => <Object>[],
        _ => throw StateError('Unexpected request ${request.url}'),
      };
      return http.Response(
        jsonEncode(response),
        200,
        headers: const {'content-type': 'application/json'},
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

    await tester.pumpWidget(
      MaterialApp(home: SocietyAdminCommunityRulesPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Community rule').first);
    await tester.pumpAndSettle();
    expect(find.text('Rule details'), findsOneWidget);
    expect(find.text(ruleDescription), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Violations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Community rule').last);
    await tester.pumpAndSettle();

    expect(find.text('Violation details'), findsOneWidget);
    expect(find.text(violationDescription), findsOneWidget);
  });
}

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
