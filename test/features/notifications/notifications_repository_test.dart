import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/notifications/data/notification_item.dart';
import 'package:jinanam_property_member/features/notifications/data/notifications_repository.dart';

void main() {
  const session = AuthSession(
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

  test('loads notifications with the authenticated session', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/notifications');
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(request.headers['x-society-id'], 'society-1');
      expect(request.headers['x-unit-id'], 'unit-1');
      return http.Response(
        jsonEncode({
          'notifications': [
            {
              'id': 'notification-1',
              'title': 'Community update',
              'body': 'A new announcement is available.',
              'isRead': false,
              'createdAt': '2026-12-15T10:00:00.000Z',
              'moduleKey': 'ANNOUNCEMENTS',
              'route': '/resident/announcements',
            },
          ],
          'unreadCount': 1,
        }),
        200,
      );
    });

    final repository = NotificationsRepository(
      sessionStore: _MemorySessionStore(session),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    final notifications = await repository.loadNotifications();

    expect(notifications, hasLength(1));
    expect(notifications.single.title, 'Community update');
    expect(notifications.single.read, isFalse);
    expect(notifications.single.createdAt, DateTime.utc(2026, 12, 15, 10));
    expect(notifications.single.linkUrl, '/resident/announcements');
  });

  test('parses actionable pending visitor notification metadata', () {
    final notification = NotificationItem.fromJson({
      'id': 'notification-visitor-1',
      'title': 'Visitor waiting',
      'body': 'A visitor is waiting at the gate.',
      'isRead': false,
      'createdAt': '2026-12-15T10:00:00.000Z',
      'templateKey': 'VISITOR_APPROVAL_REQUEST',
      'visitorStatus': 'PENDING_APPROVAL',
      'metadata': {
        'requiresAction': true,
        'visitorId': 'visitor-1',
        'visitorStatus': 'PENDING_APPROVAL',
      },
    });

    expect(notification.type, 'VISITOR_APPROVAL_REQUEST');
    expect(notification.visitorId, 'visitor-1');
    expect(notification.canRespondToVisitor, isTrue);
    expect(
      NotificationItem.fromJson({
        'id': 'notification-visitor-2',
        'title': 'Visitor response',
        'body': 'This visitor was already accepted.',
        'isRead': true,
        'visitorStatus': 'APPROVED',
        'metadata': {
          'requiresAction': true,
          'visitorId': 'visitor-2',
        },
      }).canRespondToVisitor,
      isFalse,
    );
  });

  test('uses the documented routes and payload for token and read actions',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response('', 204);
    });
    final repository = NotificationsRepository(
      sessionStore: _MemorySessionStore(session),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await repository.markAsRead('notification/1');
    await repository.markAllAsRead();
    await repository.registerDeviceToken(token: 'fcm-token', platform: 'IOS');
    await repository.unregisterDeviceToken('fcm-token');

    expect(
      requests.map((request) => '${request.method} ${request.url.path}'),
      [
        'PATCH /api/notifications/notification%2F1/read',
        'PATCH /api/notifications/read-all',
        'POST /api/notifications/register-token',
        'POST /api/notifications/unregister-token',
      ],
    );
    expect(requests[1].headers['x-society-id'], 'society-1');
    expect(requests[1].headers['x-unit-id'], 'unit-1');
    expect(
      jsonDecode(requests[2].body),
      {'token': 'fcm-token', 'platform': 'IOS'},
    );
    expect(jsonDecode(requests[3].body), {'token': 'fcm-token'});
  });
}

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

  AuthSession? session;

  @override
  Future<void> clear() async {
    session = null;
  }

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> save(AuthSession value) async {
    session = value;
  }
}
