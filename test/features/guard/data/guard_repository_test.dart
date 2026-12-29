import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/guard/data/guard_repository.dart';

void main() {
  test('GUARD profiles are selectable as Security profiles', () {
    final profile = _guardSession().profile;

    expect(profile.family, AuthRoleFamily.security);
    expect(profile.isSelectable, isTrue);
    expect(profile.roleLabel, 'Security');
  });

  test('unit choices format labels and exclude parking units', () {
    final flat = GuardUnit.fromJson({
      'id': 'flat-1',
      'number': 'A-0101',
      'blockName': 'Block A',
      'displayName': null,
      'unitCategory': 'FLAT',
    });
    final parking = GuardUnit.fromJson({
      'id': 'parking-1',
      'number': 'P1-01',
      'blockName': 'P1',
      'displayName': null,
      'unitCategory': 'PARKING',
    });

    expect(flat.label, 'A-0101');
    expect(flat.isDisplayable, isTrue);
    expect(parking.isDisplayable, isFalse);
  });

  test('parses resident pass results with an empty mobile or purpose', () {
    final visitor = GuardVisitorLookup.fromJson({
      'id': 'expected-visitor-1',
      'visitorCode': '1200',
      'unitId': 'unit-1',
      'unitLabel': 'A-101',
      'visitorName': 'Guest Visitor',
      'countryCode': '+91',
      'mobileNumber': '',
      'numberOfGuests': 1,
      'vehicleNumber': '',
      'purpose': '',
      'subPurpose': null,
      'notes': null,
      'source': 'PRE_APPROVED',
      'expectedVisitorId': 'expected-visitor-1',
    });

    expect(visitor.mobileNumber, isEmpty);
    expect(visitor.purpose, isEmpty);
  });

  group('GuardRepository', () {
    test('uploads visitor photos to the signed Cloudinary endpoint', () async {
      final directory = await Directory.systemTemp.createTemp('guard-photo-');
      final photo = File('${directory.path}/visitor.jpg');
      await photo.writeAsBytes([1, 2, 3]);
      addTearDown(() => directory.delete(recursive: true));

      final signatureClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/uploads/sign');
        expect(
          request.url.queryParameters['folder'],
          'haventria/gatekeeper/visitors',
        );
        return http.Response(
          jsonEncode({
            'cloudName': 'demo-cloud',
            'apiKey': 'api-key',
            'timestamp': 123,
            'signature': 'signed-value',
            'folder': 'haventria/gatekeeper/visitors',
          }),
          200,
        );
      });
      final uploadClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.path,
          '/v1_1/demo-cloud/image/upload',
        );
        return http.Response(
          jsonEncode({'secure_url': 'https://cdn.example.test/visitor.jpg'}),
          200,
        );
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: _MemoryShiftStore(),
        client: signatureClient,
        uploadClient: uploadClient,
        baseUrl: Uri.parse('https://api.example.test/api'),
      )..setShiftRequired(false);

      final url = await repository.uploadVisitorPhoto(XFile(photo.path));

      expect(url, 'https://cdn.example.test/visitor.jpg');
      repository.close();
      signatureClient.close();
      uploadClient.close();
    });

    test('unlocks a shift without persisting the passcode', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'guardShiftToken': 'shift-token',
            'staffMember': {
              'id': 'staff-1',
              'name': 'Guard One',
              'designation': 'Security Guard',
              'department': 'Security',
              'passcode': '123456',
            },
            'societyName': 'Green Residency',
          }),
          200,
        );
      });
      final shiftStore = _MemoryShiftStore();
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: shiftStore,
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final shift = await repository.unlockShift(
        '123456',
        gateId: 'gate-1',
      );

      expect(request.method, 'POST');
      expect(
        request.url.path,
        '/api/gatekeeper/guard-auth/verify',
      );
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(jsonDecode(request.body), {'passcode': '123456'});
      expect(shift.token, 'shift-token');
      expect(shift.gateId, 'gate-1');
      expect(shiftStore.saved?.staffId, 'staff-1');
      expect(shiftStore.saved?.profileKey, 'guard-profile');
      expect(shiftStore.saved?.gateId, 'gate-1');
      expect(shiftStore.saved?.toJson(), isNot(contains('passcode')));

      repository.close();
      client.close();
    });

    test('sends guard shift and society scope headers to guard APIs', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode([
            {
              'id': 'gate-1',
              'name': 'North Gate',
              'forEntry': true,
              'forExit': true,
            },
          ]),
          200,
        );
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: _MemoryShiftStore(
          const GuardShiftSession(
            token: 'shift-token',
            staffId: 'staff-1',
            name: 'Guard One',
            designation: null,
            department: null,
          ),
        ),
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final gates = await repository.loadGates();

      expect(gates.single.name, 'North Gate');
      expect(request.headers['x-guard-token'], 'shift-token');
      expect(request.headers['x-guard-staff-id'], 'staff-1');
      expect(request.headers['x-society-id'], 'society-1');
      expect(request.headers['x-org-id'], 'org-1');

      repository.close();
      client.close();
    });

    test('loads gate choices before a guard shift is unlocked', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode([
            {
              'id': 'gate-1',
              'name': 'North Gate',
              'forEntry': true,
              'forExit': true,
            },
          ]),
          200,
        );
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: _MemoryShiftStore(),
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final gates = await repository.loadGates(includeShift: false);

      expect(gates.single.name, 'North Gate');
      expect(request.headers['x-society-id'], 'society-1');
      expect(request.headers.containsKey('x-guard-token'), isFalse);

      repository.close();
      client.close();
    });

    test('loads the authenticated guard name from the current-user API',
        () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(jsonEncode({'name': 'Ravi Kumar'}), 200);
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: _MemoryShiftStore(),
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final name = await repository.loadCurrentGuardName();

      expect(name, 'Ravi Kumar');
      expect(request.method, 'GET');
      expect(request.url.path, '/api/auth/me');
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(request.headers.containsKey('x-guard-token'), isFalse);

      repository.close();
      client.close();
    });

    test('allows admin guard access without a guard shift token', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode([
            {
              'id': 'gate-1',
              'name': 'North Gate',
              'forEntry': true,
              'forExit': true,
            },
          ]),
          200,
        );
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_adminGuardSession()),
        shiftStore: _MemoryShiftStore(),
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      )..setShiftRequired(false);

      final gates = await repository.loadGates();

      expect(gates.single.name, 'North Gate');
      expect(request.headers.containsKey('x-guard-token'), isFalse);
      expect(request.headers.containsKey('x-guard-staff-id'), isFalse);

      repository.close();
      client.close();
    });

    test('allows Security access without a guard shift token', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode([
            {
              'id': 'gate-1',
              'name': 'North Gate',
              'forEntry': true,
              'forExit': true,
            },
          ]),
          200,
        );
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: _MemoryShiftStore(),
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      )..setShiftRequired(false);

      final gates = await repository.loadGates();

      expect(gates.single.name, 'North Gate');
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(request.headers.containsKey('x-guard-token'), isFalse);
      expect(request.headers.containsKey('x-guard-staff-id'), isFalse);

      repository.close();
      client.close();
    });

    test('clears an expired guard shift and requests another unlock', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'message': 'Expired'}), 401),
      );
      final shiftStore = _MemoryShiftStore(
        const GuardShiftSession(
          token: 'expired-token',
          staffId: 'staff-1',
          name: 'Guard One',
          designation: null,
          department: null,
        ),
      );
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: shiftStore,
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );
      String? expiryMessage;
      repository.setOnShiftExpired((message) => expiryMessage = message);

      await expectLater(
        repository.loadGates(),
        throwsA(
          isA<GuardException>().having(
            (error) => error.shiftExpired,
            'shiftExpired',
            isTrue,
          ),
        ),
      );
      expect(shiftStore.saved, isNull);
      expect(expiryMessage, contains('expired'));

      repository.close();
      client.close();
    });

    test('rejects a visitor entry without a photo before making a request',
        () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('{}', 200);
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: _MemoryShiftStore(
          const GuardShiftSession(
            token: 'shift-token',
            staffId: 'staff-1',
            name: 'Guard One',
            designation: null,
            department: null,
          ),
        ),
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.checkInVisitor(
          unitId: 'unit-1',
          name: 'Visitor',
          mobileNumber: '+91 9876543210',
          purpose: 'Guest',
          photoUrl: '',
        ),
        throwsA(
          isA<GuardException>().having(
            (error) => error.message,
            'message',
            contains('photo'),
          ),
        ),
      );
      expect(requests, 0);

      repository.close();
      client.close();
    });

    test('sends web-compatible visit and pre-approved pass details', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'id': 'visitor-1',
            'name': 'Visitor',
            'mobileNumber': '+91 9876543210',
            'unitLabel': 'A-101',
            'purpose': 'Courier',
            'subPurpose': 'India Post',
            'approvalStatus': 'PENDING_APPROVAL',
            'overdue': false,
          }),
          200,
        );
      });
      final repository = GuardRepository(
        sessionStore: _MemoryAuthStore(_guardSession()),
        shiftStore: _MemoryShiftStore(
          const GuardShiftSession(
            token: 'shift-token',
            staffId: 'staff-1',
            name: 'Guard One',
            designation: null,
            department: null,
          ),
        ),
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final visitor = await repository.checkInVisitor(
        unitId: 'unit-1',
        name: 'Visitor',
        mobileNumber: '+91 9876543210',
        photoUrl: 'https://example.test/visitor.jpg',
        purpose: 'Courier',
        subPurpose: 'India Post',
        numberOfGuests: 2,
        visitorCode: '1200',
        expectedVisitorId: 'expected-visitor-1',
      );

      expect(jsonDecode(request.body), {
        'unitId': 'unit-1',
        'gateId': null,
        'entryReasonId': null,
        'purpose': 'Courier',
        'subPurpose': 'India Post',
        'name': 'Visitor',
        'mobileNumber': '+91 9876543210',
        'photoUrl': 'https://example.test/visitor.jpg',
        'vehicleNumber': null,
        'note': null,
        'numberOfGuests': 2,
        'visitorCode': '1200',
        'expectedVisitorId': 'expected-visitor-1',
      });
      expect(visitor.purpose, 'Courier');
      expect(visitor.subPurpose, 'India Post');

      repository.close();
      client.close();
    });
  });
}

AuthSession _guardSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'guard-profile',
        role: 'GUARD',
        label: 'Green Residency',
        sublabel: 'Security Guard',
        orgId: 'org-1',
        societyId: 'society-1',
        hasSecurityAccess: true,
        hasAdminAccess: false,
      ),
      requiresPasswordChange: false,
    );

AuthSession _adminGuardSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'guard-admin-profile',
        role: 'GUARD',
        label: 'Green Residency',
        sublabel: 'Guard (impersonated)',
        orgId: 'org-1',
        societyId: 'society-1',
        hasSecurityAccess: true,
        hasAdminAccess: true,
      ),
      requiresPasswordChange: false,
    );

class _MemoryAuthStore implements AuthSessionStore {
  _MemoryAuthStore(this.session);

  AuthSession? session;

  @override
  Future<void> clear() async {
    session = null;
  }

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> save(AuthSession session) async {
    this.session = session;
  }
}

class _MemoryShiftStore implements GuardShiftStore {
  _MemoryShiftStore([this.saved]);

  GuardShiftSession? saved;

  @override
  Future<void> clear() async {
    saved = null;
  }

  @override
  Future<GuardShiftSession?> read() async => saved;

  @override
  Future<void> save(GuardShiftSession session) async {
    saved = session;
  }

  @override
  Future<void> setGateId(String gateId) async {
    if (saved != null) saved = saved!.withGateId(gateId);
  }
}
