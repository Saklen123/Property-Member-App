import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/helpdesk/data/helpdesk_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/helpdesk/presentation/pages/society_admin_helpdesk_page.dart';
import 'package:jinanam_property_member/features/society_admin/units_users/data/units_users_repository.dart';

void main() {
  testWidgets('automatically shows new open requests in the admin list', (
    tester,
  ) async {
    var requestExists = false;
    final client = MockClient((request) async {
      if (request.method == 'GET' &&
          request.url.path == '/api/helpdesk/tickets') {
        expect(request.url.queryParameters['status'], 'OPEN');
        return http.Response(
          jsonEncode(requestExists ? [_ticketJson()] : []),
          200,
        );
      }
      if (request.method == 'GET' &&
          request.url.path == '/api/helpdesk/categories') {
        return http.Response('[]', 200);
      }
      if (request.method == 'GET' && request.url.path == '/api/units') {
        return http.Response('[]', 200);
      }
      fail('Unexpected request ${request.method} ${request.url}');
    });
    final sessionStore = _MemorySessionStore();
    final helpdeskRepository = HelpdeskRepository(
      client: client,
      sessionStore: sessionStore,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    final unitsRepository = SocietyAdminUnitsUsersRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );
    addTearDown(() {
      helpdeskRepository.close();
      unitsRepository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHelpdeskPage(
          helpdeskRepository: helpdeskRepository,
          unitsRepository: unitsRepository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No open requests yet.'), findsOneWidget);

    requestExists = true;
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();

    expect(find.text('HD-1001'), findsOneWidget);
  });
}

Map<String, Object?> _ticketJson() => {
      'id': 'ticket-1',
      'ticketNumber': 'HD-1001',
      'requestType': 'PERSONAL',
      'categoryId': 'maintenance',
      'categoryName': 'Maintenance',
      'unitId': 'unit-1',
      'unitNumber': 'A-101',
      'status': 'NEW',
      'isUrgent': false,
      'createdAt': '2026-12-12T10:00:00.000Z',
      'closedAt': null,
      'raisedByName': 'A Resident',
      'raisedByRole': 'RESIDENT',
      'description': 'The tap is leaking.',
      'attachmentUrls': [],
      'feedbackRating': null,
      'feedbackComment': null,
      'events': [],
    };

class _MemorySessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'admin-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'admin:1',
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
