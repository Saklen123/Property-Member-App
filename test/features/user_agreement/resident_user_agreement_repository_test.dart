import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/user_agreement/data/user_agreement_repository.dart';
import 'package:jinanam_property_member/features/user_agreement/presentation/pages/resident_user_agreement_page.dart';
import 'package:jinanam_property_member/routes/app_routes.dart';

void main() {
  test('loads published agreement status and accepts the agreement', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      expect(request.headers['authorization'], 'Bearer resident-token');
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'accepted': false,
            'agreement': {
              'id': 'agreement-1',
              'version': 'v1',
              'title': 'Resident Terms',
              'content':
                  '<p>Residents must follow <strong>society rules</strong>.</p>'
                      '<ul><li>Keep noise down.</li></ul>',
              'publishedAt': '2026-12-01T10:00:00.000Z',
            },
          }),
          200,
        );
      }
      if (request.method == 'POST') {
        expect(request.url.path,
            '/api/user-agreement/resident/accept/agreement-1');
        return http.Response(
          jsonEncode({
            'id': 'acceptance-1',
            'agreementId': 'agreement-1',
            'userId': 'resident-1',
          }),
          200,
        );
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);

    final repository = ResidentUserAgreementRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(repository.close);

    final status = await repository.loadStatus();
    await repository.accept(status.agreement!.id);

    expect(status.accepted, isFalse);
    expect(status.agreement!.title, 'Resident Terms');
    expect(
      status.agreement!.content,
      'Residents must follow society rules.\n\n• Keep noise down.',
    );
    expect(requests.map((request) => request.method), ['GET', 'POST']);
  });

  testWidgets('shows readable agreement text at first resident login',
      (tester) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      return http.Response(
        jsonEncode({
          'accepted': false,
          'agreement': {
            'id': 'agreement-1',
            'version': 'v1',
            'title': 'Resident Terms',
            'content':
                '<h2>Welcome</h2><p>Residents &amp; visitors must comply.</p>'
                    '<p>Keep shared areas clean.</p>',
            'publishedAt': '2026-12-01T10:00:00.000Z',
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final repository = ResidentUserAgreementRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentUserAgreementPage(
          isLoginGate: true,
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final agreementText =
        tester.widget<Text>(find.textContaining('Residents & visitors'));
    expect(
      agreementText.data,
      'Welcome\nResidents & visitors must comply.\n'
      'Keep shared areas clean.',
    );
    expect(find.textContaining('<p>'), findsNothing);
    expect(find.text('I Agree'), findsOneWidget);
  });

  testWidgets('skips the accepted agreement page at resident login', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      return http.Response(
        jsonEncode({
          'accepted': true,
          'agreement': {
            'id': 'agreement-1',
            'version': 'v1',
            'title': 'Resident Terms',
            'content': '<p>Already accepted terms.</p>',
            'publishedAt': '2026-12-01T10:00:00.000Z',
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final repository = ResidentUserAgreementRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentUserAgreementPage(
          isLoginGate: true,
          repository: repository,
        ),
        routes: {
          AppRoutes.residentRulesGate: (_) =>
              const Scaffold(body: Text('Rules gate')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rules gate'), findsOneWidget);
    expect(find.text('User Agreement'), findsNothing);
    expect(find.text('Resident Terms'), findsNothing);
    expect(find.text('I Agree'), findsNothing);
  });
}

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'resident-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'resident:unit-1',
          role: 'RESIDENT',
          label: 'Resident',
          sublabel: 'A-101',
          unitId: 'unit-1',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
