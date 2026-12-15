import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/community_rules/data/community_rules_repository.dart';
import 'package:jinanam_property_member/features/community_rules/presentation/pages/resident_community_rules_page.dart';
import 'package:jinanam_property_member/routes/app_routes.dart';

void main() {
  testWidgets('requires each active rule before opening the resident home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final response = switch ((request.method, request.url.path)) {
        ('GET', '/api/community-rules/resident/acknowledgment') => {
            'acknowledgedAt': null,
          },
        ('GET', '/api/community-rules/resident/rules') => [
            _rule('rule-1'),
            _rule('rule-2'),
            _rule('rule-3'),
            _rule('rule-4'),
          ],
        ('POST', '/api/community-rules/resident/acknowledge') => {
            'acknowledgedAt': '2026-12-02T07:00:00.000Z',
          },
        _ => throw StateError(
            'Unexpected request: ${request.method} ${request.url}'),
      };
      return http.Response(
        jsonEncode(response),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final repository = _repository(client);
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentCommunityRulesPage(
          isLoginGate: true,
          repository: repository,
        ),
        routes: {
          AppRoutes.residentHome: (_) =>
              const Scaffold(body: Text('Resident home')),
        },
      ),
    );
    await tester.pumpAndSettle();

    final checkbox = find.byType(CheckboxListTile);
    final nextButton = find.widgetWithText(FilledButton, 'Next rule');
    expect(find.text('Rule 1 of 4'), findsOneWidget);
    expect(checkbox, findsOneWidget);
    expect(tester.widget<FilledButton>(nextButton).onPressed, isNull);
    expect(find.text('Resident home'), findsNothing);

    for (var index = 0; index < 3; index++) {
      await tester.tap(checkbox);
      await tester.pump();
      expect(tester.widget<FilledButton>(nextButton).onPressed, isNotNull);
      await tester.tap(nextButton);
      await tester.pumpAndSettle();
      expect(find.text('Rule ${index + 2} of 4'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsOneWidget);
    }

    final continueButton = find.widgetWithText(
      FilledButton,
      'Agree and continue',
    );
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
    await tester.tap(checkbox);
    await tester.pump();
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);

    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    expect(find.text('Resident home'), findsOneWidget);
    expect(
      requests.where((request) => request.method == 'POST'),
      hasLength(1),
    );
  });

  testWidgets('shows the login gate for rules published after acceptance',
      (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final response = switch ((request.method, request.url.path)) {
        ('GET', '/api/community-rules/resident/acknowledgment') => {
            'acknowledgedAt': '2026-12-02T07:00:00.000Z',
          },
        ('GET', '/api/community-rules/resident/rules') => [
            _rule(
              'rule-new',
              createdAt: '2026-12-03T07:00:00.000Z',
              updatedAt: '2026-12-03T07:00:00.000Z',
            ),
          ],
        ('POST', '/api/community-rules/resident/acknowledge') => {
            'acknowledgedAt': '2026-12-04T07:00:00.000Z',
          },
        _ => throw StateError(
            'Unexpected request: ${request.method} ${request.url}'),
      };
      return http.Response(
        jsonEncode(response),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final repository = _repository(client);
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentCommunityRulesPage(
          isLoginGate: true,
          repository: repository,
        ),
        routes: {
          AppRoutes.residentHome: (_) =>
              const Scaffold(body: Text('Resident home')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rule 1 of 1'), findsOneWidget);
    expect(find.text('Resident home'), findsNothing);
    final checkbox = find.byType(CheckboxListTile);
    await tester.tap(checkbox);
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Agree and continue'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Resident home'), findsOneWidget);
    expect(
      requests.where((request) => request.method == 'POST'),
      hasLength(1),
    );
  });

  testWidgets('skips the login gate after acknowledging the current policy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final response = switch ((request.method, request.url.path)) {
        ('GET', '/api/community-rules/resident/acknowledgment') => {
            'acknowledgedAt': '2026-12-02T07:00:00.000Z',
          },
        ('GET', '/api/community-rules/resident/rules') => [
            _rule('rule-1', updatedAt: '2026-12-04T07:00:00.000Z'),
            _rule('rule-2', updatedAt: '2026-12-04T07:00:00.000Z'),
            _rule('rule-3', updatedAt: '2026-12-04T07:00:00.000Z'),
            _rule('rule-4', updatedAt: '2026-12-04T07:00:00.000Z'),
          ],
        _ => throw StateError(
            'Unexpected request: ${request.method} ${request.url}'),
      };
      return http.Response(
        jsonEncode(response),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final repository = _repository(client);
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentCommunityRulesPage(
          isLoginGate: true,
          repository: repository,
        ),
        routes: {
          AppRoutes.residentHome: (_) =>
              const Scaffold(body: Text('Resident home')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Resident home'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(
      requests.where((request) => request.method == 'POST'),
      isEmpty,
    );
  });

  testWidgets('keeps login blocked when no active rules are returned', (
    tester,
  ) async {
    final client = MockClient((request) async {
      final response = switch ((request.method, request.url.path)) {
        ('GET', '/api/community-rules/resident/acknowledgment') => {
            'acknowledgedAt': null,
          },
        ('GET', '/api/community-rules/resident/rules') => <Object?>[],
        _ => throw StateError(
            'Unexpected request: ${request.method} ${request.url}'),
      };
      return http.Response(
        jsonEncode(response),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final repository = _repository(client);
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentCommunityRulesPage(
          isLoginGate: true,
          repository: repository,
        ),
        routes: {
          AppRoutes.residentHome: (_) =>
              const Scaffold(body: Text('Resident home')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No rules have been published yet.'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Resident home'), findsNothing);
  });

  testWidgets('clears the session and opens login after a 401 response', (
    tester,
  ) async {
    final sessionStore = _MemorySessionStore();
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({'message': 'Unauthorized'}),
        401,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final repository = _repository(client, sessionStore: sessionStore);
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentCommunityRulesPage(
          isLoginGate: true,
          repository: repository,
        ),
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Login screen')),
          AppRoutes.residentHome: (_) =>
              const Scaffold(body: Text('Resident home')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Login screen'), findsOneWidget);
    expect(find.text('Resident home'), findsNothing);
    expect(sessionStore.cleared, isTrue);
  });
}

CommunityRulesRepository _repository(
  http.Client client, {
  AuthSessionStore? sessionStore,
}) =>
    CommunityRulesRepository(
      client: client,
      sessionStore: sessionStore ?? _MemorySessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );

Map<String, Object?> _rule(
  String id, {
  String createdAt = '2026-12-01T07:00:00.000Z',
  String updatedAt = '2026-12-01T07:00:00.000Z',
}) =>
    {
      'id': id,
      'title': 'Community rule $id',
      'description': 'Please review this rule.',
      'documentUrl': null,
      'fineAmount': null,
      'acceptedAt': null,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };

class _MemorySessionStore implements AuthSessionStore {
  bool cleared = false;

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
  Future<void> save(AuthSession session) async {}

  @override
  Future<void> clear() async {
    cleared = true;
  }
}
