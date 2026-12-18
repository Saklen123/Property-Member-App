import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/notifications/data/notifications_repository.dart';
import 'package:jinanam_property_member/features/notifications/presentation/notification_inbox_page.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_repository.dart';

void main() {
  testWidgets('lists notifications and marks all as read', (tester) async {
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode([
            {
              'id': 'notification-1',
              'title': 'Community update',
              'message': 'A new announcement is available.',
              'read': false,
              'createdAt': '2026-12-15T10:00:00.000Z',
            },
          ]),
          200,
        );
      }
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/notifications/read-all');
      return http.Response('', 204);
    });
    final repository = NotificationsRepository(
      sessionStore: _MemorySessionStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationInboxPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Community update'), findsOneWidget);
    expect(find.text('A new announcement is available.'), findsOneWidget);
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();

    expect(find.text('Mark all read'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('accepts a pending visitor from the inbox', (tester) async {
    final fixture = await _pumpVisitorInbox(tester, action: 'approve');
    addTearDown(fixture.dispose);

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(
      fixture.requests,
      contains('POST /api/me/visitors/visitor-1/approve'),
    );
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Decline'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('declines a pending visitor from the inbox', (tester) async {
    final fixture = await _pumpVisitorInbox(tester, action: 'reject');
    addTearDown(fixture.dispose);

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(
      fixture.requests,
      contains('POST /api/me/visitors/visitor-1/reject'),
    );
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Decline'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Future<_VisitorInboxFixture> _pumpVisitorInbox(
  WidgetTester tester, {
  required String action,
}) async {
  String? responseStatus;
  final requests = <String>[];
  final client = MockClient((request) async {
    requests.add('${request.method} ${request.url.path}');
    if (request.method == 'GET' && request.url.path == '/api/notifications') {
      return http.Response(
        jsonEncode([
          {
            'id': 'notification-visitor-1',
            'title': 'Visitor waiting',
            'message': 'A visitor is waiting at the gate.',
            'isRead': responseStatus != null,
            'createdAt': '2026-12-15T10:00:00.000Z',
            'templateKey': 'VISITOR_APPROVAL_REQUEST',
            'visitorStatus': responseStatus ?? 'PENDING_APPROVAL',
            'metadata': {
              'requiresAction': true,
              'visitorId': 'visitor-1',
              'visitorStatus': 'PENDING_APPROVAL',
            },
          },
        ]),
        200,
      );
    }
    if (request.method == 'POST' &&
        request.url.path == '/api/me/visitors/visitor-1/$action') {
      expect(jsonDecode(request.body), {
        'unitId': 'unit-1',
        'societyId': 'society-1',
      });
      responseStatus = action == 'approve' ? 'APPROVED' : 'REJECTED';
      return http.Response('', 204);
    }
    if (request.method == 'PATCH' &&
        request.url.path == '/api/notifications/notification-visitor-1/read') {
      return http.Response('', 204);
    }
    fail('Unexpected request ${request.method} ${request.url}');
  });
  final notificationRepository = NotificationsRepository(
    sessionStore: _MemorySessionStore(),
    client: client,
    baseUrl: Uri.parse('https://api.example.test/api'),
  );
  final visitorRepository = VisitorsRepository(
    sessionStore: _MemorySessionStore(),
    client: client,
    baseUrl: Uri.parse('https://api.example.test/api'),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: NotificationInboxPage(
        repository: notificationRepository,
        visitorRepository: visitorRepository,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _VisitorInboxFixture(
    requests: requests,
    client: client,
    notificationRepository: notificationRepository,
    visitorRepository: visitorRepository,
  );
}

class _VisitorInboxFixture {
  const _VisitorInboxFixture({
    required this.requests,
    required this.client,
    required this.notificationRepository,
    required this.visitorRepository,
  });

  final List<String> requests;
  final http.Client client;
  final NotificationsRepository notificationRepository;
  final VisitorsRepository visitorRepository;

  void dispose() {
    notificationRepository.close();
    visitorRepository.close();
    client.close();
  }
}

class _MemorySessionStore implements AuthSessionStore {
  @override
  Future<void> clear() async {}

  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'resident-1',
          role: 'RESIDENT',
          label: 'Resident',
          sublabel: 'A-101',
          societyId: 'society-1',
          unitId: 'unit-1',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> save(AuthSession session) async {}
}
