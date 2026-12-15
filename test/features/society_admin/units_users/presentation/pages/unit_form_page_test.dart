import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/data/units_users_models.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/data/units_users_repository.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/presentation/pages/unit_form_page.dart';

void main() {
  testWidgets('creates a block from the Add Unit form', (tester) async {
    final client = MockClient((request) async {
      if (request.method == 'POST' && request.url.path == '/api/blocks') {
        return http.Response('{}', 200);
      }
      if (request.method == 'GET' && request.url.path == '/api/blocks') {
        return http.Response(
          jsonEncode([
            {'id': 'block-a', 'name': 'A'},
            {'id': 'block-b', 'name': 'B'},
          ]),
          200,
        );
      }
      fail('Unexpected request ${request.method} ${request.url}');
    });
    final repository = SocietyAdminUnitsUsersRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _MemorySessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: UnitFormPage(
          repository: repository,
          blocks: const [SocietyAdminBlock(id: 'block-a', name: 'A')],
        ),
      ),
    );

    await tester.tap(find.text('Create a block'));
    await tester.pumpAndSettle();

    expect(find.text('Add block'), findsNWidgets(2));
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'B',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add block'));
    await tester.pumpAndSettle();

    expect(find.text('B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _MemorySessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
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

  @override
  Future<void> save(AuthSession session) async {}

  @override
  Future<void> clear() async {}
}
