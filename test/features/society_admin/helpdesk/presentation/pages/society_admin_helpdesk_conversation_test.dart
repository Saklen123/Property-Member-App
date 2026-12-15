import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/helpdesk/data/helpdesk_repository.dart';
import 'package:jinanam_property_member/features/society_admin/helpdesk/presentation/pages/society_admin_helpdesk_ticket_page.dart';

void main() {
  testWidgets('separates resident conversation from internal notes', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(jsonEncode(_ticketJson()), 200);
      }
      return http.Response('{}', 200);
    });
    final repository = HelpdeskRepository(
      client: client,
      sessionStore: _MemorySessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(client.close);
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHelpdeskTicketPage(
          ticketId: 'ticket-1',
          categories: const [],
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Resident Communication'), findsOneWidget);
    expect(find.text('Internal Team Notes'), findsOneWidget);
    expect(find.text('Resident update'), findsOneWidget);
    expect(find.text('Admin reply'), findsOneWidget);
    expect(find.text('Private admin note'), findsNothing);
    final residentBubble = tester.getRect(
      find.byKey(const ValueKey('helpdesk-comment-resident-comment')),
    );
    final adminBubble = tester.getRect(
      find.byKey(const ValueKey('helpdesk-comment-admin-comment')),
    );
    final otherAdminBubble = tester.getRect(
      find.byKey(const ValueKey('helpdesk-comment-other-admin-comment')),
    );
    expect(otherAdminBubble.center.dx, lessThan(adminBubble.center.dx));
    expect(residentBubble.center.dx, lessThan(adminBubble.center.dx));

    await tester.tap(find.text('Internal Team Notes'));
    await tester.pumpAndSettle();

    expect(find.text('Private admin note'), findsOneWidget);
    expect(find.text('Resident update'), findsNothing);
    expect(find.text('Write an internal team note...'), findsOneWidget);
  });
}

Map<String, Object?> _ticketJson() => {
      'id': 'ticket-1',
      'ticketNumber': 'HD-1001',
      'requestType': 'PERSONAL',
      'categoryId': 'maintenance',
      'categoryName': 'Maintenance',
      'unitId': 'unit-42',
      'unitNumber': 'A-101',
      'status': 'OPEN',
      'isUrgent': false,
      'createdAt': '2026-12-01T10:00:00.000Z',
      'closedAt': null,
      'raisedByName': 'A Resident',
      'raisedByRole': 'RESIDENT',
      'description': 'The tap is leaking.',
      'attachmentUrls': [],
      'feedbackRating': null,
      'events': [
        _commentEvent(
          id: 'resident-comment',
          note: 'Resident update',
          audience: 'RESIDENT',
          createdAt: '2026-12-01T10:01:00.000Z',
          byName: 'A Resident',
          byRole: 'RESIDENT',
          byUserId: 'resident-user',
        ),
        _commentEvent(
          id: 'other-admin-comment',
          note: 'Other admin reply',
          audience: 'RESIDENT',
          createdAt: '2026-12-01T10:01:20.000Z',
          byName: 'Another Admin',
          byRole: 'SOCIETY_ADMIN',
          byUserId: 'other-admin-user',
        ),
        _commentEvent(
          id: 'admin-comment',
          note: 'Admin reply',
          audience: 'RESIDENT',
          createdAt: '2026-12-01T10:01:30.000Z',
          byName: 'Govind',
          byRole: 'SOCIETY_ADMIN',
          byUserId: 'admin-user',
        ),
        _commentEvent(
          id: 'internal-comment',
          note: 'Private admin note',
          audience: 'ADMIN_INTERNAL',
          createdAt: '2026-12-01T10:02:00.000Z',
        ),
      ],
    };

String _accessTokenFor(String userId) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({'sub': userId})));
  return 'e30.$payload.signature';
}

Map<String, Object?> _commentEvent({
  required String id,
  required String note,
  required String audience,
  required String createdAt,
  String byName = 'HelpDesk Team',
  String byRole = 'SOCIETY_ADMIN',
  String byUserId = 'admin-user',
}) =>
    {
      'id': id,
      'byUserId': byUserId,
      'eventType': 'COMMENT',
      'note': note,
      'byName': byName,
      'byRole': byRole,
      'audience': audience,
      'readBy': [],
      'before': null,
      'after': null,
      'createdAt': createdAt,
      'attachments': [],
    };

class _MemorySessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => AuthSession(
        accessToken: _accessTokenFor('admin-user'),
        refreshToken: 'refresh-token',
        profile: const AuthProfile(
          key: 'admin:1',
          role: 'SOCIETY_ADMIN',
          label: 'Society Admin',
          sublabel: 'Admin',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
