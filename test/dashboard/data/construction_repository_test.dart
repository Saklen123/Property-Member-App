import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/dashboard/data/construction_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('ConstructionRepository', () {
    test('does not prefix office and shop block names with Wing', () {
      final office = ConstructionBlock(
        id: 'office',
        name: 'Office Wing',
        status: ConstructionStatus.pending,
      );
      final shop = ConstructionBlock(
        id: 'shop',
        name: 'Wing Shop',
        status: ConstructionStatus.pending,
      );

      expect(office.displayName, 'Office');
      expect(shop.displayName, 'Shop');
    });

    test('loads and parses construction data with resident authorization',
        () async {
      final sessionStore = _MemorySessionStore(_residentSession());
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch (request.url.path) {
          '/api/construction/blocks' => [
              {
                'id': 'block-1',
                'name': 'A Wing',
                'constructionStatus': 'UNDER_CONSTRUCTION',
              }
            ],
          '/api/construction/units' => [
              {
                'id': 'unit-1',
                'number': 'A-101',
                'blockId': 'block-1',
                'blockName': 'A Wing',
                'constructionStatus': 'COMPLETED',
                'floorId': 'floor-1',
                'isRefuge': false,
                'isDeleted': false,
              }
            ],
          '/api/construction/floors' => [
              {
                'id': 'floor-1',
                'blockId': 'block-1',
                'code': '01',
                'label': 'First Floor',
                'constructionStatus': 'COMPLETE',
                'sortOrder': 1,
                'isRefuge': false,
                'unitCount': 4,
                'constructionPercentage': 100,
              }
            ],
          '/api/construction/logs' => [
              {
                'id': 'log-1',
                'entityType': 'UNIT',
                'entityId': 'unit-1',
                'byName': 'Site Manager',
                'field': 'constructionStatus',
                'before': 'PENDING',
                'after': 'COMPLETED',
                'note': 'Work completed',
                'createdAt': '2025-01-02T03:04:00.000Z',
                'documents': [
                  {
                    'id': 'doc-1',
                    'unitId': 'unit-1',
                    'label': 'Registration Certificate.pdf',
                    'fileUrl': 'https://files.example.test/certificate.pdf',
                    'uploadedByName': 'Society Admin',
                    'createdAt': '2025-01-02T03:04:00.000Z',
                  },
                  {
                    'id': 'doc-2',
                    'unitId': 'unit-1',
                    'label': 'Approval.pdf',
                    'fileUrl': 'https://files.example.test/approval.pdf',
                    'uploadedByName': 'Society Admin',
                    'createdAt': '2025-01-02T03:04:00.000Z',
                  },
                ],
              }
            ],
          '/api/construction/progress' => [
              {
                'societyId': 'society-1',
                'wings': [
                  {
                    'blockId': 'block-1',
                    'name': 'Wing A',
                    'completionPercentage': 66.6,
                    'completedCount': 2,
                    'totalCount': 4,
                  }
                ],
                'office': null,
                'shop': null,
                'myFlat': {
                  'unitId': 'unit-1',
                  'status': 'COMPLETED',
                  'isRefuge': false,
                  'completionPercentage': 100,
                },
              }
            ],
          _ => throw StateError('Unexpected URL: ${request.url}'),
        };
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final overview = await repository.load();

      expect(requests, hasLength(5));
      expect(
        requests.map((request) => request.url.path),
        containsAll([
          '/api/construction/blocks',
          '/api/construction/units',
          '/api/construction/floors',
          '/api/construction/logs',
          '/api/construction/progress',
        ]),
      );
      for (final request in requests) {
        expect(request.headers['authorization'], 'Bearer access-token');
      }
      expect(overview.myUnitId, 'unit-1');
      expect(
          overview.blocks.single.status, ConstructionStatus.underConstruction);
      expect(overview.blocks.single.displayName, 'Wing A');
      expect(overview.units.single.number, 'A-101');
      expect(overview.floors.single.status, ConstructionStatus.completed);
      expect(overview.floors.single.percentage, 100);
      expect(overview.logs.single.title, 'Work completed');
      expect(overview.logs.single.actor, 'Site Manager');
      expect(
        overview.logs.single.documents.map((document) => document.id),
        ['doc-1', 'doc-2'],
      );
      final progress = overview.progress.single;
      expect(progress.myFlat?.completionPercentage, 100);
      expect(progress.wings.single.completionPercentage, 66.6);
      expect(progress.wings.single.completedCount, 2);
      expect(
          requests
              .singleWhere(
                (request) => request.url.path == '/api/construction/progress',
              )
              .url
              .queryParameters['unitId'],
          'unit-1');
      client.close();
    });

    test('loads construction documents with their website fields', () async {
      late http.Request request;
      final client = MockClient((value) async {
        request = value;
        return http.Response(
          jsonEncode([
            {
              'id': 'document-1',
              'unitId': null,
              'label': 'Building approval.pdf',
              'fileUrl': 'https://files.example.test/approval.pdf',
              'uploadedByName': 'Society Admin',
              'createdAt': '2025-01-02T03:04:00.000Z',
            }
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final documents = await repository.loadDocuments(societyAdmin: false);

      expect(request.url.path, '/api/construction/documents');
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(documents, hasLength(1));
      expect(documents.single.label, 'Building approval.pdf');
      expect(documents.single.uploadedByName, 'Society Admin');
      expect(documents.single.unitId, isNull);
      client.close();
    });

    test('downloads construction documents through the authenticated route',
        () async {
      late http.Request request;
      final client = MockClient((value) async {
        request = value;
        return http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {
            'content-type': 'application/pdf',
            'content-disposition': 'attachment; filename="approval.pdf"',
          },
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );
      final document = ConstructionDocument.fromJson({
        'id': 'document/1',
        'unitId': null,
        'label': 'Building approval.pdf',
        'fileUrl': 'https://files.example.test/approval.pdf',
        'uploadedByName': null,
        'createdAt': '2025-01-02T03:04:00.000Z',
      });

      final download = await repository.downloadDocument(
        document: document,
        societyAdmin: false,
        inline: true,
      );

      expect(
        request.url.path,
        '/api/construction/documents/document%2F1/download',
      );
      expect(request.url.queryParameters['inline'], 'true');
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(download.bytes, [1, 2, 3]);
      expect(download.fileName, 'approval.pdf');
      expect(download.contentType, 'application/pdf');
      client.close();
    });

    test('downloads update attachments through the web preview route',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((value) async {
        requests.add(value);
        return http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {
            'content-type': 'application/pdf',
            'content-disposition': 'inline; filename="certificate.pdf"',
          },
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final preview = await repository.downloadUpdateDocument(
        updateId: 'update-1',
        document: _constructionDocument('doc-1', 'unit-1'),
        societyAdmin: false,
        inline: true,
      );
      final attachment = await repository.downloadUpdateDocument(
        updateId: 'update-1',
        document: _constructionDocument('doc-1', 'unit-1'),
        societyAdmin: false,
      );

      expect(requests, hasLength(2));
      for (final request in requests) {
        expect(
          request.url.path,
          '/api/construction/updates/update-1/documents/doc-1',
        );
        expect(request.headers['authorization'], 'Bearer access-token');
      }
      expect(requests[0].url.queryParameters['mode'], 'inline');
      expect(requests[1].url.queryParameters['mode'], 'attachment');
      expect(preview.bytes, [1, 2, 3]);
      expect(attachment.fileName, 'certificate.pdf');
      expect(preview.contentType, 'application/pdf');
      repository.close();
      client.close();
    });

    test('downloads update attachments as a server-generated ZIP', () async {
      late http.Request request;
      final client = MockClient((value) async {
        request = value;
        return http.Response.bytes(
          [80, 75, 3, 4],
          200,
          headers: {
            'content-type': 'application/zip',
            'content-disposition':
                'attachment; filename="update-1-documents.zip"',
          },
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final download = await repository.downloadUpdateDocumentsZip(
        updateId: 'update-1',
        societyAdmin: false,
      );

      expect(
        request.url.path,
        '/api/construction/updates/update-1/documents/zip',
      );
      expect(request.headers['authorization'], 'Bearer access-token');
      expect(download.bytes, [80, 75, 3, 4]);
      expect(download.fileName, 'update-1-documents.zip');
      expect(download.contentType, 'application/zip');
      repository.close();
      client.close();
    });

    test('does not request data for a non-resident session', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      final session = _residentSession();
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(
          AuthSession(
            accessToken: session.accessToken,
            refreshToken: session.refreshToken,
            profile: const AuthProfile(
              key: 'admin:society-1',
              role: 'SOCIETY_ADMIN',
              label: 'Society Admin',
              sublabel: 'Admin',
            ),
            requiresPasswordChange: false,
          ),
        ),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.load(),
        throwsA(isA<ConstructionException>()),
      );

      expect(requestCount, 0);
      client.close();
    });

    test('loads read-only construction data for a Society Admin session',
        () async {
      final requests = <http.Request>[];
      final session = _societyAdminSession();
      final clientWithStructure = MockClient((request) async {
        requests.add(request);
        final response = request.url.path == '/api/construction/structure'
            ? {
                'blocks': [],
                'floors': [],
                'units': [],
                'completionPercentage': 63.5,
              }
            : <Object?>[];
        return http.Response(
          jsonEncode(response),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final structureRepository = ConstructionRepository(
        client: clientWithStructure,
        sessionStore: _MemorySessionStore(session),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final overview = await structureRepository.loadForSocietyAdmin();

      expect(requests, hasLength(2));
      expect(requests.every((request) => request.method == 'GET'), isTrue);
      expect(
        requests.every(
          (request) =>
              request.headers['authorization'] == 'Bearer access-token',
        ),
        isTrue,
      );
      expect(overview.myUnitId, isNull);
      expect(overview.completionPercentage, 63.5);
      expect(
        requests.map((request) => request.url.path),
        containsAll([
          '/api/construction/structure',
          '/api/construction/logs',
        ]),
      );
      clientWithStructure.close();
    });

    test('identifies the endpoint and field for malformed API data', () async {
      final client = MockClient((request) async {
        final payload = request.url.path == '/api/construction/units'
            ? [
                {
                  'id': 'unit-1',
                  'number': 'A-101',
                  'blockId': 'block-1',
                  'blockName': 'A Wing',
                  'constructionStatus': 'COMPLETED',
                  'floorId': null,
                  'isRefuge': false,
                }
              ]
            : <Object?>[];
        return http.Response(
          jsonEncode(payload),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final repository = ConstructionRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.load(),
        throwsA(
          isA<ConstructionException>().having(
            (error) => error.message,
            'message',
            contains(
              'Invalid construction/units response at item 1: '
              'Invalid "isDeleted" in construction unit',
            ),
          ),
        ),
      );
      client.close();
    });
  });
}

AuthSession _residentSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'resident:unit-1',
        role: 'RESIDENT',
        label: 'A-101',
        sublabel: 'Resident',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

AuthSession _societyAdminSession() => const AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'admin:society-1',
        role: 'SOCIETY_ADMIN',
        label: 'Society Admin',
        sublabel: 'Admin',
      ),
      requiresPasswordChange: false,
    );

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

  final AuthSession session;

  @override
  Future<void> save(AuthSession value) async {}

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}
}

ConstructionDocument _constructionDocument(String id, String? unitId) =>
    ConstructionDocument.fromJson({
      'id': id,
      'unitId': unitId,
      'label': '$id.pdf',
      'fileUrl': 'https://files.example.test/$id.pdf',
      'uploadedByName': 'Society Admin',
      'createdAt': '2025-01-02T03:04:00.000Z',
    });
