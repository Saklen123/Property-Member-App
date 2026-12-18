import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_repository.dart';
import 'package:jinanam_property_member/features/visitors/presentation/pages/resident_visitors_page.dart';
import 'package:jinanam_property_member/features/visitors/presentation/resident_visitor_filter.dart';
import 'package:jinanam_property_member/features/visitors/presentation/resident_visitor_filter_navigation_request.dart';

void main() {
  testWidgets('applies a visitor filter requested by notification',
      (tester) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gatekeeper/resident/visitors/summary':
          return _jsonResponse({
            'total': 0,
            'currentIn': 0,
            'currentOut': 0,
            'preApproved': 0,
          });
        case '/api/gatekeeper/resident/visitors':
        case '/api/gatekeeper/resident/visitors/pre-visitors':
          return _jsonResponse([]);
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    addTearDown(client.close);
    final repository = VisitorsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

    await tester.pumpWidget(
      MaterialApp(home: ResidentVisitorsPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(find.text('All Visitors'), findsOneWidget);

    ResidentVisitorFilterNavigationRequest.openFilter(
      ResidentVisitorFilter.checkedOut,
    );
    await tester.pumpAndSettle();

    expect(find.text('All Visitors'), findsNothing);
    expect(find.text('Current Out'), findsWidgets);
  });

  testWidgets('requires the same core visitor fields as the website',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var createRequests = 0;
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gatekeeper/resident/visitors/summary':
          return _jsonResponse({
            'total': 0,
            'currentIn': 0,
            'currentOut': 0,
            'preApproved': 0,
          });
        case '/api/gatekeeper/resident/visitors':
        case '/api/gatekeeper/resident/visitors/pre-visitors':
          return _jsonResponse([]);
        case '/api/gatekeeper/resident/visitors/pre-visitor':
          createRequests++;
          return _jsonResponse({});
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    addTearDown(client.close);
    final repository = VisitorsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

    await tester.pumpWidget(
      MaterialApp(home: ResidentVisitorsPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Visitor'));
    await tester.pumpAndSettle();

    final submitButton = find.widgetWithText(FilledButton, 'Add Visitor');
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Visitor Code is required.'), findsOneWidget);
    expect(find.text('Purpose is required.'), findsOneWidget);
    expect(find.text('Provider / brand is required.'), findsNothing);
    expect(find.text('Enter a whole number of at least 1.'), findsOneWidget);

    final purposeDropdown = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(purposeDropdown);
    await tester.tap(purposeDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courier').last);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Provider / brand is required.'), findsOneWidget);
    expect(createRequests, 0);
  });

  testWidgets('shows a back button when opened from another page',
      (tester) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gatekeeper/resident/visitors/summary':
          return _jsonResponse({
            'total': 0,
            'currentIn': 0,
            'currentOut': 0,
            'preApproved': 0,
          });
        case '/api/gatekeeper/resident/visitors':
        case '/api/gatekeeper/resident/visitors/pre-visitors':
          return _jsonResponse([]);
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    addTearDown(client.close);
    final repository = VisitorsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => ResidentVisitorsPage(
                      repository: repository,
                    ),
                  ),
                ),
                child: const Text('Open visitors'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open visitors'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Open visitors'), findsOneWidget);
  });

  testWidgets('shows visitor logs that have no check-in timestamp',
      (tester) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gatekeeper/resident/visitors/summary':
          return _jsonResponse({
            'total': 1,
            'currentIn': 0,
            'currentOut': 0,
            'preApproved': 0,
          });
        case '/api/gatekeeper/resident/visitors':
          return _jsonResponse([
            _visitorLogJson(
              status: 'PENDING',
              checkedInAt: null,
            ),
          ]);
        case '/api/gatekeeper/resident/visitors/pre-visitors':
          return _jsonResponse([]);
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    addTearDown(client.close);
    final repository = VisitorsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

    await tester.pumpWidget(
      MaterialApp(home: ResidentVisitorsPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Date unavailable'), findsOneWidget);
    expect(find.textContaining('Invalid Visitors response'), findsNothing);
  });

  testWidgets('approves a pending visitor request and refreshes its status',
      (tester) async {
    var accepted = false;
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gatekeeper/resident/visitors/summary':
          return _jsonResponse({
            'total': 1,
            'currentIn': 0,
            'currentOut': 0,
            'preApproved': 0,
          });
        case '/api/gatekeeper/resident/visitors':
          return _jsonResponse([
            _visitorLogJson(
              status: 'CHECKED_IN',
              approvalStatus: accepted ? 'APPROVED' : null,
            ),
          ]);
        case '/api/gatekeeper/resident/visitors/pre-visitors':
          return _jsonResponse([]);
        case '/api/me/visitors/log-1/approve':
          expect(request.method, 'POST');
          accepted = true;
          return http.Response('', 204);
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    addTearDown(client.close);
    final repository = VisitorsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

    await tester.pumpWidget(
      MaterialApp(home: ResidentVisitorsPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    final avatar = tester.widget<Image>(find.byType(Image).first);
    expect(avatar.image, isA<NetworkImage>());
    expect(
      (avatar.image as NetworkImage).url,
      'https://example.com/avatar.jpg',
    );
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Pending Approval'), findsOneWidget);
    expect(find.text('Courier · India Post'), findsOneWidget);
    await tester.tap(find.text('Ravi Kumar'));
    await tester.pumpAndSettle();
    expect(find.text('Driving licence'), findsOneWidget);
    expect(find.text('Called resident'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Approve'));
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();

    expect(accepted, isTrue);
    expect(find.text('Approve'), findsNothing);
    expect(find.text('Visitor request approved.'), findsOneWidget);
  });

  testWidgets('cancels a pending visitor request with confirmation',
      (tester) async {
    var cancelled = false;
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gatekeeper/resident/visitors/summary':
          return _jsonResponse({
            'total': 1,
            'currentIn': 0,
            'currentOut': 0,
            'preApproved': 0,
          });
        case '/api/gatekeeper/resident/visitors':
          return _jsonResponse([
            _visitorLogJson(
              status: cancelled ? 'REJECTED' : 'CHECKED_IN',
              approvalStatus: cancelled ? 'REJECTED' : 'PENDING_APPROVAL',
            ),
          ]);
        case '/api/gatekeeper/resident/visitors/pre-visitors':
          return _jsonResponse([]);
        case '/api/me/visitors/log-1/reject':
          expect(request.method, 'POST');
          cancelled = true;
          return http.Response('', 204);
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    addTearDown(client.close);
    final repository = VisitorsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

    await tester.pumpWidget(
      MaterialApp(home: ResidentVisitorsPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel visitor request?'), findsOneWidget);
    await tester.tap(find.text('Cancel request'));
    await tester.pumpAndSettle();

    expect(cancelled, isTrue);
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('Visitor request cancelled.'), findsOneWidget);
  });
}

Map<String, Object?> _visitorLogJson({
  required String status,
  String? approvalStatus,
  Object? checkedInAt = '2026-11-29T04:30:00.000Z',
}) =>
    {
      'id': 'log-1',
      'unitId': 'unit-1',
      'unitLabel': 'Wing A - 101',
      'gateId': 'gate-1',
      'entryReasonId': 'reason-1',
      'entryReasonName': 'Guest',
      'purpose': 'Courier',
      'subPurpose': 'India Post',
      'visitorCode': null,
      'name': 'Ravi Kumar',
      'mobileNumber': '+91 98765 12345',
      'vehicleNumber': 'MH 12 CD 5678',
      'note': 'Called resident',
      'idProof': 'Driving licence',
      'photoUrl': 'https://example.com/avatar.jpg',
      'markedAsRegular': false,
      'status': status,
      'approvalStatus': approvalStatus,
      'checkedInAt': checkedInAt,
      'checkedOutAt': null,
      'overdue': false,
    };

http.Response _jsonResponse(Object body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

AuthSession _session() => const AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'profile-1',
        role: 'RESIDENT',
        label: 'Resident',
        sublabel: 'Flat A-101',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

class _SessionStore implements AuthSessionStore {
  _SessionStore(this.session);

  final AuthSession session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
