import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/file_manager/data/file_manager_models.dart';
import 'package:jinanam_property_member/features/file_manager/data/file_manager_repository.dart';

void main() {
  group('FileManagerRepository', () {
    test('loads unit files and society files from resident-scoped routes',
        () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer resident-token');
        if (request.url.path ==
            '/api/admin-files/resident/my-unit-files') {
          return http.Response(jsonEncode([_fileJson()]), 200);
        }
        if (request.url.path ==
            '/api/admin-files/resident/society-files') {
          return http.Response(
            jsonEncode([_fileJson(folderName: 'Community Documents')]),
            200,
          );
        }
        fail('Unexpected request ${request.url}');
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final unitFiles = await repository.loadMyUnitFiles();
      final societyFiles = await repository.loadSocietyFiles();

      expect(unitFiles.single.fileName, 'Agreement.pdf');
      expect(unitFiles.single.folderName, isNull);
      expect(societyFiles.single.folderName, 'Community Documents');
    });

    test('uploads and updates only the resident file fields', () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        expect(request.headers['Authorization'], 'Bearer resident-token');
        if (request.method == 'POST') {
          expect(
            request.url.path,
            '/api/admin-files/resident/my-unit-files',
          );
          expect(jsonDecode(request.body), {
            'fileName': 'Agreement.pdf',
            'fileUrl': 'https://files.example.com/agreement.pdf',
            'filePublicId': 'resident/agreement',
            'description': 'Signed copy',
          });
        } else {
          expect(request.method, 'PATCH');
          expect(
            request.url.path,
            '/api/admin-files/resident/files/file-1',
          );
          expect(jsonDecode(request.body), {
            'fileName': 'Updated agreement.pdf',
            'description': 'Updated copy',
          });
        }
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = _repository(client);

      await repository.uploadUnitFile(
        fileName: 'Agreement.pdf',
        fileUrl: 'https://files.example.com/agreement.pdf',
        filePublicId: 'resident/agreement',
        description: 'Signed copy',
      );
      await repository.updateUnitFile(
        id: 'file-1',
        fileName: 'Updated agreement.pdf',
        description: 'Updated copy',
      );

      expect(requests, 2);
    });

    test('downloads files through the authorized resident route', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.path,
          '/api/admin-files/resident/download/file-1',
        );
        expect(request.url.queryParameters['inline'], 'true');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response.bytes(
          [37, 80, 68, 70],
          200,
          headers: {
            'content-type': 'application/pdf',
            'content-disposition': 'inline; filename="agreement.pdf"',
          },
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final downloaded = await repository.downloadFile(
        file: _managedFile(),
        inline: true,
      );

      expect(downloaded.fileName, 'agreement.pdf');
      expect(downloaded.contentType, 'application/pdf');
      expect(downloaded.bytes, [37, 80, 68, 70]);
    });

    test('uploads selected files through the signed folder', () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/uploads/sign') {
          expect(request.url.queryParameters['folder'],
              'haventria/admin-files/documents');
          expect(request.headers['Authorization'], 'Bearer resident-token');
          return http.Response(
            jsonEncode({
              'cloudName': 'demo',
              'apiKey': '123',
              'timestamp': 123456,
              'signature': 'signed',
              'folder': 'haventria/admin-files/documents',
            }),
            200,
          );
        }
        expect(request.url.host, 'api.cloudinary.com');
        expect(request.url.path, '/v1_1/demo/raw/upload');
        return http.Response(
          jsonEncode({
            'secure_url': 'https://files.example.com/agreement.pdf',
            'public_id': 'resident/agreement',
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final upload = await repository.uploadFile(
        ResidentFileUpload(
          name: 'agreement.pdf',
          length: () async => 4,
          openRead: () => Stream.value([37, 80, 68, 70]),
        ),
      );

      expect(upload.$1, 'https://files.example.com/agreement.pdf');
      expect(upload.$2, 'resident/agreement');
    });

    test('rejects non-resident sessions without making API requests', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = FileManagerRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyUnitFiles(),
        throwsA(
          isA<FileManagerException>().having(
            (error) => error.message,
            'message',
            'File Manager is available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });
  });
}

FileManagerRepository _repository(http.Client client) => FileManagerRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

Map<String, Object?> _fileJson({String? folderName}) => {
      'id': 'file-1',
      'fileName': 'Agreement.pdf',
      'fileUrl': 'https://files.example.com/agreement.pdf',
      'filePublicId': 'resident/agreement',
      'description': 'Signed copy',
      'createdAt': '2026-10-12T10:00:00.000Z',
      'updatedAt': '2026-10-12T10:00:00.000Z',
      'uploadedByName': 'Tarun',
      'uploadedByUserId': 'user-1',
      'updatedByName': null,
      'lastAction': 'uploaded',
      'visibility': 'ALL_MEMBERS',
      if (folderName != null) 'folderName': folderName,
    };

ResidentManagedFile _managedFile() =>
    ResidentManagedFile.fromJson(_fileJson());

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
