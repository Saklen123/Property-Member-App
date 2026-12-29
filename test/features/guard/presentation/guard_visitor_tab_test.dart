import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/guard/data/guard_repository.dart';
import 'package:jinanam_property_member/features/guard/presentation/widgets/guard_tabs.dart';

void main() {
  testWidgets('approves a pending visitor from the Guard app', (tester) async {
    var approved = false;
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/units':
          return http.Response('[]', 200);
        case '/api/gatekeeper/visitors/pending-approvals':
          return http.Response(
            jsonEncode(approved ? [] : [_pendingVisitor()]),
            200,
          );
        case '/api/gatekeeper/visitors/visitor-1/approve':
          expect(request.method, 'POST');
          approved = true;
          return http.Response(jsonEncode(_pendingVisitor()), 200);
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardVisitorTab(
            repository: repository,
            gateId: 'gate-1',
            isActive: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending').first);
    await tester.pumpAndSettle();

    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
    await tester.ensureVisible(find.text('Accept'));
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(approved, isTrue);
    expect(find.text('Visitor approved.'), findsOneWidget);
    expect(find.text('Guest Visitor'), findsNothing);
  });

  testWidgets('declines a pending visitor after confirmation', (tester) async {
    var declined = false;
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/units':
          return http.Response('[]', 200);
        case '/api/gatekeeper/visitors/pending-approvals':
          return http.Response(
            jsonEncode(declined ? [] : [_pendingVisitor()]),
            200,
          );
        case '/api/gatekeeper/visitors/visitor-1/cancel':
          expect(request.method, 'POST');
          declined = true;
          return http.Response(jsonEncode(_pendingVisitor()), 200);
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardVisitorTab(
            repository: repository,
            gateId: 'gate-1',
            isActive: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending').first);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Decline'));
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(find.text('Decline visitor?'), findsOneWidget);
    await tester.tap(find.text('Decline').last);
    await tester.pumpAndSettle();

    expect(declined, isTrue);
    expect(find.text('Visitor declined.'), findsOneWidget);
  });

  testWidgets('selecting a searchable resident unit updates the form', (
    tester,
  ) async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode([
          {
            'id': 'unit-1',
            'number': 'A-101',
            'blockName': null,
            'displayName': null,
            'unitCategory': 'FLAT',
          },
        ]),
        200,
      );
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardVisitorTab(
            repository: repository,
            gateId: 'gate-1',
            isActive: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Search and select unit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'A-101');
    await tester.pumpAndSettle();
    await tester.tap(find.text('A-101').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('A-101'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fetches a resident pass and prefills visitor details', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/units':
          return http.Response(
            jsonEncode([
              {
                'id': 'unit-1',
                'number': '101',
                'blockName': 'A',
                'displayName': null,
                'unitCategory': 'FLAT',
              },
            ]),
            200,
          );
        case '/api/gatekeeper/visitors/lookup':
          expect(request.method, 'GET');
          expect(request.url.queryParameters['q'], '1200');
          return http.Response(
            jsonEncode([
              {
                'id': 'expected-visitor-1',
                'visitorCode': '1200',
                'unitId': 'unit-1',
                'unitLabel': 'A-101',
                'visitorName': 'Guest Visitor',
                'countryCode': '+91',
                'mobileNumber': '9876543210',
                'numberOfGuests': 2,
                'vehicleNumber': '',
                'purpose': 'Delivery (Grocery)',
                'subPurpose': 'Zepto',
                'notes': 'Leave at reception',
                'expectedDate': '2026-12-15',
                'expectedTime': null,
                'source': 'PRE_APPROVED',
                'photoUrl': null,
                'expectedVisitorId': 'expected-visitor-1',
                'isRepeatVisitor': false,
              },
            ]),
            200,
          );
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardVisitorTab(
            repository: repository,
            gateId: 'gate-1',
            isActive: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('visitor-lookup-code')),
      '1200',
    );
    await tester.tap(find.text('Fetch details'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Pre-approved pass loaded for Guest Visitor'),
      findsOneWidget,
    );
    expect(find.text('A-101'), findsOneWidget);
    expect(find.text('Guest Visitor'), findsOneWidget);
    expect(find.text('Delivery (Grocery)'), findsOneWidget);
    expect(find.text('Zepto'), findsOneWidget);
    expect(find.text('Leave at reception'), findsOneWidget);
    expect(find.text('Invalid visitor code'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('looks up visitor details by mobile number while registering', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/units':
          return http.Response(
            jsonEncode([
              {
                'id': 'unit-1',
                'number': '101',
                'blockName': 'A',
                'displayName': null,
                'unitCategory': 'FLAT',
              },
            ]),
            200,
          );
        case '/api/gatekeeper/visitors/lookup':
          expect(request.method, 'GET');
          expect(request.url.queryParameters['q'], '+91 9876543210');
          return http.Response(
            jsonEncode([
              {
                'id': 'expected-visitor-1',
                'visitorCode': '1200',
                'unitId': 'unit-1',
                'unitLabel': 'A-101',
                'visitorName': 'Guest Visitor',
                'countryCode': '+91',
                'mobileNumber': '9876543210',
                'numberOfGuests': 2,
                'vehicleNumber': '',
                'purpose': 'Delivery (Grocery)',
                'subPurpose': 'Zepto',
                'notes': 'Leave at reception',
                'expectedDate': '2026-12-24',
                'expectedTime': null,
                'source': 'PRE_APPROVED',
                'photoUrl': null,
                'expectedVisitorId': 'expected-visitor-1',
                'isRepeatVisitor': false,
              },
            ]),
            200,
          );
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardVisitorTab(
            repository: repository,
            gateId: 'gate-1',
            isActive: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final mobileField = find.byKey(const ValueKey('visitor-mobile-number'));
    await tester.ensureVisible(mobileField);
    await tester.enterText(
      find.descendant(of: mobileField, matching: find.byType(TextField)),
      '9876543210',
    );
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(find.text('Guest Visitor'), findsOneWidget);
    expect(
      find.textContaining('Pre-approved pass loaded for Guest Visitor'),
      findsOneWidget,
    );
    expect(find.text('A-101'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows upcoming visitors from active resident passes', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/units':
          return http.Response(
            jsonEncode([
              {
                'id': 'unit-1',
                'number': '101',
                'blockName': 'A',
                'displayName': null,
                'unitCategory': 'FLAT',
              },
            ]),
            200,
          );
        case '/api/gatekeeper/visitors/upcoming':
          expect(request.method, 'GET');
          return http.Response(
            jsonEncode([
              {
                'id': 'expected-visitor-1',
                'unitId': 'unit-1',
                'name': 'Upcoming Guest',
                'phone': '+91 9876543210',
                'visitorCode': '1200',
                'unitLabel': 'A-101',
                'expectedDate': '2026-12-16',
                'expectedArrivalAt': '2026-12-16T10:30:00.000Z',
                'purpose': 'Guest',
                'category': 'Guest',
                'numberOfGuests': 2,
                'vehicleNumber': 'KA01AB1234',
                'preApprovedByName': 'Resident One',
              },
            ]),
            200,
          );
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardVisitorTab(
            repository: repository,
            gateId: 'gate-1',
            isActive: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Upcoming Visitor'));
    await tester.tap(find.text('Upcoming Visitor'));
    await tester.pumpAndSettle();

    expect(find.text('Visitors expected at this gate'), findsOneWidget);
    expect(find.text('Upcoming Guest'), findsOneWidget);
    expect(find.textContaining('A-101'), findsOneWidget);
    expect(find.textContaining('Expected 16/12/2026, 10:30'), findsOneWidget);
    expect(find.textContaining('+91 9876543210'), findsOneWidget);
    expect(find.textContaining('KA01AB1234'), findsOneWidget);
    expect(find.textContaining('2 guests'), findsOneWidget);
    expect(find.text('Pass code: 1200'), findsOneWidget);

    await tester
        .tap(find.byKey(const ValueKey('upcoming-visitor-expected-visitor-1')));
    await tester.pumpAndSettle();
    expect(find.text('Visitor details'), findsOneWidget);
    expect(find.text('16/12/2026, 10:30'), findsOneWidget);
    expect(find.text('1200'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filters staff by category and opens a full-screen profile', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/gatekeeper/staff');
      return http.Response(
        jsonEncode([
          _guardStaff(
            id: 'resident-1',
            name: 'Resident Staffer',
            category: 'RESIDENT_STAFF',
          ),
          _guardStaff(
            id: 'site-1',
            name: 'Site Staffer',
            category: 'SITE_STAFF',
          ),
        ]),
        200,
      );
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardStaffTab(repository: repository, gateId: 'gate-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Resident Staffer'), findsOneWidget);
    expect(find.text('Site Staffer'), findsNothing);
    expect(
      tester
          .widget<InkWell>(find.byKey(const ValueKey('call-staff-resident-1')))
          .onTap,
      isNotNull,
    );

    await tester.tap(find.text('Site staff'));
    await tester.pumpAndSettle();

    expect(find.text('Site Staffer'), findsOneWidget);
    expect(find.text('Resident Staffer'), findsNothing);
    await tester.tap(find.text('Site Staffer'));
    await tester.pumpAndSettle();

    expect(find.text('Staff details'), findsOneWidget);
    expect(find.text('Site Staffer'), findsOneWidget);
    final phoneTile = find.ancestor(
      of: find.text('+15550101'),
      matching: find.byType(ListTile),
    );
    expect(tester.widget<ListTile>(phoneTile).onTap, isNotNull);
  });

  testWidgets('opens visitor cards in full screen with clickable phone', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/units':
          return http.Response('[]', 200);
        case '/api/gatekeeper/visitors/pending-approvals':
          final visitor = _pendingVisitor()
            ..['photoUrl'] = 'https://files.example/visitor.jpg';
          return http.Response(jsonEncode([visitor]), 200);
        default:
          throw StateError('Unexpected request ${request.url}');
      }
    });
    final repository = GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuardVisitorTab(
            repository: repository,
            gateId: 'gate-1',
            isActive: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending').first);
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<InkWell>(
            find.byKey(const ValueKey('call-visitor-visitor-1')),
          )
          .onTap,
      isNotNull,
    );
    await tester.tap(find.text('Guest Visitor'));
    await tester.pumpAndSettle();

    expect(find.text('Visitor details'), findsOneWidget);
    expect(find.text('A-0502'), findsOneWidget);
    expect(
      find.text('Delivery (Grocery), Delivery (Grocery), Zepto'),
      findsOneWidget,
    );
    expect(find.text('Leave at reception'), findsOneWidget);
    final phoneTile = find.ancestor(
      of: find.text('+91 9876543210'),
      matching: find.byType(ListTile),
    );
    expect(tester.widget<ListTile>(phoneTile).onTap, isNotNull);
    await tester.tap(
      find.byKey(const ValueKey('view-visitor-photo-visitor-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Visitor photo'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}

Map<String, Object?> _pendingVisitor() => {
      'id': 'visitor-1',
      'name': 'Guest Visitor',
      'mobileNumber': '+91 9876543210',
      'unitLabel': 'A-0502',
      'vehicleNumber': null,
      'entryReasonName': 'Delivery (Grocery)',
      'purpose': 'Delivery (Grocery)',
      'subPurpose': 'Zepto',
      'note': 'Leave at reception',
      'approvalStatus': 'PENDING_APPROVAL',
      'createdAt': null,
      'arrivedAt': null,
      'checkedInAt': null,
      'checkedOutAt': null,
      'createdByName': null,
      'approvedByName': null,
      'photoUrl': null,
      'overdue': false,
    };

Map<String, Object?> _guardStaff({
  required String id,
  required String name,
  required String category,
}) =>
    {
      'id': id,
      'name': name,
      'staffType': category,
      'isInside': false,
      'designation': 'Driver',
      'unitNumber': 'A-0502',
      'unitNumbers': ['A-0502'],
      'phone': '+15550101',
      'code': 'S001',
      'status': 'ACTIVE',
    };

class _MemoryAuthStore implements AuthSessionStore {
  @override
  Future<void> clear() async {}

  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'guard-profile',
          role: 'GUARD',
          label: 'Green Residency',
          sublabel: 'Security Guard',
          orgId: 'org-1',
          societyId: 'society-1',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> save(AuthSession session) async {}
}

class _MemoryShiftStore implements GuardShiftStore {
  @override
  Future<void> clear() async {}

  @override
  Future<GuardShiftSession?> read() async => const GuardShiftSession(
        token: 'shift-token',
        staffId: 'staff-1',
        name: 'Guard One',
        designation: null,
        department: null,
      );

  @override
  Future<void> save(GuardShiftSession session) async {}

  @override
  Future<void> setGateId(String gateId) async {}
}
