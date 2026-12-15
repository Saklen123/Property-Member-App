import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/community_rules/data/community_rules_repository.dart';

void main() {
  group('CommunityRulesRepository', () {
    test('loads acknowledgment, active rules, and resident violations',
        () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer resident-token');
        switch (request.url.path) {
          case '/api/community-rules/resident/acknowledgment':
            return http.Response(
              jsonEncode({'acknowledgedAt': '2026-10-12T10:00:00.000Z'}),
              200,
            );
          case '/api/community-rules/resident/rules':
            return http.Response(jsonEncode([_ruleJson()]), 200);
          case '/api/community-rules/resident/my-violations':
            return http.Response(jsonEncode([_violationJson()]), 200);
          default:
            fail('Unexpected request ${request.url}');
        }
      });
      addTearDown(client.close);
      final repository = CommunityRulesRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final acknowledgment = await repository.loadAcknowledgment();
      final rules = await repository.loadActiveRules();
      final violations = await repository.loadMyViolations();

      expect(acknowledgment.isAcknowledged, isTrue);
      expect(rules.single.title, 'Keep common areas clean');
      expect(rules.single.fineAmount, 250000);
      expect(violations.single.status, 'OPEN');
      expect(violations.single.objection, isNull);
    });

    test('acknowledges rules and submits resident objection evidence URLs',
        () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/community-rules/resident/acknowledge') {
          expect(request.method, 'POST');
          return http.Response(
            jsonEncode({'acknowledgedAt': '2026-10-12T10:00:00.000Z'}),
            201,
          );
        }
        expect(
          request.url.path,
          '/api/community-rules/violations/violation-1/object',
        );
        expect(request.method, 'POST');
        expect(jsonDecode(request.body), {
          'text': 'This was not my unit.',
          'evidenceUrls': ['https://cdn.example.com/evidence.jpg'],
        });
        return http.Response(jsonEncode({'id': 'objection-1'}), 201);
      });
      addTearDown(client.close);
      final repository = CommunityRulesRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final acknowledgment = await repository.acknowledgeRules();
      await repository.submitObjection(
        violationId: 'violation-1',
        text: 'This was not my unit.',
        evidenceUrls: ['https://cdn.example.com/evidence.jpg'],
      );

      expect(acknowledgment.isAcknowledged, isTrue);
    });

    test('rejects non-resident sessions without making API requests', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = CommunityRulesRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadActiveRules(),
        throwsA(
          isA<CommunityRulesException>().having(
            (error) => error.message,
            'message',
            'Community rules and violations are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('downloads rule documents through the authenticated route', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.path,
          '/api/community-rules/resident/rules/rule-1/download',
        );
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response.bytes(
          [37, 80, 68, 70, 45],
          200,
          headers: {
            'content-type': 'application/pdf',
            'content-disposition': 'attachment; filename="rules.pdf"',
          },
        );
      });
      addTearDown(client.close);
      final repository = CommunityRulesRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final document = await repository.downloadRuleDocument(
        ruleId: 'rule-1',
        documentUrl: 'https://cdn.example.com/rules',
      );

      expect(document.fileName, 'rules.pdf');
      expect(document.contentType, 'application/pdf');
      expect(document.bytes, [37, 80, 68, 70, 45]);
    });

    test('uploads objection evidence through a signed Cloudinary request',
        () async {
      var sawSignatureRequest = false;
      var sawCloudinaryUpload = false;
      final client = MockClient((request) async {
        if (request.url.path == '/api/uploads/sign') {
          sawSignatureRequest = true;
          expect(request.method, 'POST');
          expect(
            request.url.queryParameters['folder'],
            'haventria/community-rules/objections',
          );
          expect(request.headers['Authorization'], 'Bearer resident-token');
          return http.Response(
            jsonEncode({
              'cloudName': 'demo',
              'apiKey': '123',
              'timestamp': 123456,
              'signature': 'signed',
              'folder': 'haventria/community-rules/objections',
            }),
            200,
          );
        }
        expect(request.url.host, 'api.cloudinary.com');
        sawCloudinaryUpload = true;
        expect(request.url.path, '/v1_1/demo/image/upload');
        return http.Response(
          jsonEncode({'secure_url': 'https://files.example.com/evidence.jpg'}),
          200,
        );
      });
      addTearDown(client.close);
      final repository = CommunityRulesRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final url = await repository.uploadObjectionEvidence(
        CommunityEvidenceFile(
          name: 'evidence.jpg',
          length: () async => 3,
          openRead: () => Stream.value([1, 2, 3]),
        ),
      );

      expect(sawSignatureRequest, isTrue);
      expect(sawCloudinaryUpload, isTrue);
      expect(url, 'https://files.example.com/evidence.jpg');
    });
  });
}

Map<String, Object?> _ruleJson() => {
      'id': 'rule-1',
      'title': 'Keep common areas clean',
      'description': 'Do not leave items in shared areas.',
      'documentUrl': null,
      'fineAmount': 250000,
      'acceptedAt': '2026-10-12T10:00:00.000Z',
      'createdAt': '2026-10-01T10:00:00.000Z',
      'updatedAt': '2026-10-01T10:00:00.000Z',
    };

Map<String, Object?> _violationJson() => {
      'id': 'violation-1',
      'ruleId': 'rule-1',
      'ruleTitle': 'Keep common areas clean',
      'unitId': 'unit-1',
      'unitLabel': 'A-101',
      'membershipId': 'membership-1',
      'memberName': 'Resident',
      'description': 'Items were left in the hallway.',
      'evidenceUrls': <String>[],
      'fineAmount': 250000,
      'dueDate': '2026-12-01T00:00:00.000Z',
      'status': 'OPEN',
      'outcome': null,
      'resolutionNote': null,
      'createdByName': 'Property Manager',
      'createdAt': '2026-10-20T08:30:00.000Z',
      'resolvedByName': null,
      'resolvedAt': null,
      'objection': null,
    };

AuthSession _session({String role = 'RESIDENT'}) => AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'profile-1',
        role: role,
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
