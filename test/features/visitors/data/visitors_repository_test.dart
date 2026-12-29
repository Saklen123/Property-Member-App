import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_models.dart';
import 'package:jinanam_property_member/features/visitors/data/visitors_repository.dart';

void main() {
  group('VisitorsRepository', () {
    test('loads resident summary, gate logs, and expected visitors', () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer resident-token');
        switch (request.url.path) {
          case '/api/gatekeeper/resident/visitors/summary':
            return _jsonResponse({
              'total': 4,
              'currentIn': 1,
              'currentOut': 3,
              'preApproved': 1,
            });
          case '/api/gatekeeper/resident/visitors':
            return _jsonResponse([_visitorLogJson()]);
          case '/api/gatekeeper/resident/visitors/pre-visitors':
            return _jsonResponse([_expectedVisitorJson()]);
          default:
            fail('Unexpected request ${request.url}');
        }
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final result = await repository.loadVisitors();

      expect(result.summary.currentIn, 1);
      expect(result.logs.single.name, 'Ravi Kumar');
      expect(result.logs.single.status, 'CHECKED_IN');
      expect(result.expectedVisitors.single.expectedName, 'Meera Shah');
      expect(result.expectedVisitors.single.canEdit, isTrue);
    });

    test('parses inactive expected visitors returned by the API', () {
      final json = _expectedVisitorJson()..['status'] = 'INACTIVE';

      final visitor = ResidentExpectedVisitor.fromJson(json);

      expect(visitor.status, 'INACTIVE');
      expect(visitor.canEdit, isFalse);
    });

    test('loads pending visitor requests and sends approval decisions',
        () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer resident-token');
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
              _visitorLogJson(status: 'CHECKED_IN'),
            ]);
          case '/api/gatekeeper/resident/visitors/pre-visitors':
            return _jsonResponse([]);
          case '/api/me/visitors/log-1/approve':
          case '/api/me/visitors/log-1/reject':
            expect(request.method, 'POST');
            expect(jsonDecode(request.body), {
              'unitId': 'unit-1',
              'societyId': 'society-1',
            });
            return http.Response('', 204);
          default:
            fail('Unexpected request ${request.url}');
        }
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final result = await repository.loadVisitors();

      expect(result.logs.single.requiresResidentApproval, isTrue);
      await repository.approveVisitorRequest('log-1');
      await repository.rejectVisitorRequest('log-1');
    });

    test('uses notification action unit and society context', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/me/visitors/log-1/approve');
        expect(jsonDecode(request.body), {
          'unitId': 'unit-from-notification',
          'societyId': 'society-from-notification',
        });
        return http.Response('', 204);
      });
      addTearDown(client.close);
      final repository = _repository(client);

      await repository.approveVisitorRequest(
        'log-1',
        unitId: 'unit-from-notification',
        societyId: 'society-from-notification',
      );
    });

    test('respects explicit approval status on checked-in logs', () {
      final pending = ResidentVisitorLog.fromJson(
        _visitorLogJson(status: 'CHECKED_IN', approvalStatus: 'PENDING'),
      );
      final approved = ResidentVisitorLog.fromJson(
        _visitorLogJson(status: 'CHECKED_IN', approvalStatus: 'APPROVED'),
      );

      expect(pending.requiresResidentApproval, isTrue);
      expect(approved.requiresResidentApproval, isFalse);
    });

    test('creates a pre-visitor without accepting a client unit ID', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.path,
          '/api/gatekeeper/resident/visitors/pre-visitor',
        );
        expect(request.headers['Authorization'], 'Bearer resident-token');
        expect(jsonDecode(request.body), {
          'expectedName': 'Meera Shah',
          'phone': '+91 98765 43210',
          'visitorType': 'Delivery (Grocery)',
          'subPurpose': 'Blinkit',
          'expectedDate': '2026-11-30',
          'vehicleNumber': 'NA',
          'visitorCode': 'GUEST-42',
          'guestCount': 2,
        });
        return _jsonResponse(_expectedVisitorJson());
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final visitor = await repository.createPreVisitor(
        expectedName: 'Meera Shah',
        phone: '+91 98765 43210',
        visitorType: 'Delivery (Grocery)',
        subPurpose: 'Blinkit',
        expectedDate: '2026-11-30',
        expectedTime: null,
        vehicleNumber: null,
        notes: null,
        visitorCode: 'GUEST-42',
        guestCount: 2,
      );

      expect(visitor.status, 'PRE_APPROVED');
      expect(visitor.subPurpose, 'Blinkit');
    });

    test('updates expected visitors and sends nulls to clear optional fields',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(
          request.url.path,
          '/api/gatekeeper/resident/visitors/pre-visitor/expected-1',
        );
        expect(jsonDecode(request.body), {
          'expectedName': 'Meera Shah',
          'phone': '+91 98765 43210',
          'visitorType': 'Guest',
          'subPurpose': null,
          'expectedDate': '2026-11-30',
          'expectedTime': null,
          'vehicleNumber': 'MH 12 AB 1234',
          'notes': null,
          'visitorCode': 'GUEST-42',
          'guestCount': 2,
        });
        return _jsonResponse(_expectedVisitorJson());
      });
      addTearDown(client.close);
      final repository = _repository(client);

      await repository.updatePreVisitor(
        id: 'expected-1',
        expectedName: 'Meera Shah',
        phone: '+91 98765 43210',
        visitorType: 'Guest',
        subPurpose: null,
        expectedDate: '2026-11-30',
        expectedTime: null,
        vehicleNumber: 'MH 12 AB 1234',
        notes: null,
        visitorCode: 'GUEST-42',
        guestCount: 2,
      );
    });

    test('rejects non-resident sessions before making API requests', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return _jsonResponse({});
      });
      addTearDown(client.close);
      final repository = VisitorsRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadVisitors(),
        throwsA(
          isA<VisitorsException>().having(
            (error) => error.message,
            'message',
            'Visitors are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });
  });
}

VisitorsRepository _repository(http.Client client) => VisitorsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

Map<String, Object?> _visitorLogJson({
  String status = 'CHECKED_IN',
  String? approvalStatus,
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
      'idProof': null,
      'photoUrl': null,
      'markedAsRegular': false,
      'status': status,
      'approvalStatus': approvalStatus,
      'checkedInAt': '2026-11-29T04:30:00.000Z',
      'checkedOutAt': null,
      'overdue': false,
    };

Map<String, Object?> _expectedVisitorJson() => {
      'id': 'expected-1',
      'unitId': 'unit-1',
      'expectedName': 'Meera Shah',
      'phone': '+91 98765 43210',
      'visitorType': 'Delivery (Grocery)',
      'expectedDate': '2026-11-30',
      'expectedTime': null,
      'vehicleNumber': 'MH 12 AB 1234',
      'notes': null,
      'visitorCode': 'GUEST-42',
      'guestCount': 2,
      'subPurpose': 'Blinkit',
      'status': 'PRE_APPROVED',
      'createdByUserId': 'user-1',
    };

http.Response _jsonResponse(Object body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

AuthSession _session({String role = 'RESIDENT'}) => AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'profile-1',
        role: role,
        label: 'Resident',
        sublabel: 'Flat A-101',
        societyId: 'society-1',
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
