import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/admin_files/data/society_admin_admin_files_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  test('loads Admin Files data through GET-only Society Admin endpoints',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      expect(request.headers['authorization'], 'Bearer society-admin-token');
      final Object payload;
      if (request.url.path == '/api/admin-files/folders') {
        payload = [
          {
            'id': 'folder-1',
            'name': 'Policies',
            'parentId': null,
            'fileCount': 1
          },
        ];
      } else if (request.url.path == '/api/admin-files/units') {
        payload = [
          {
            'id': 'unit-1',
            'number': 'A-101',
            'blockName': 'A',
            'ownerName': 'Test Owner',
            'fileCount': 1,
          },
        ];
      } else if (request.url.path == '/api/admin-files/haventria/folders') {
        payload = [
          {
            'id': 'project-folder-1',
            'name': 'Guides',
            'parentId': null,
            'fileCount': 1
          },
        ];
      } else if (request.url.path.endsWith('/files')) {
        payload = [_fileRecord];
      } else {
        return http.Response('', 404);
      }
      return http.Response(jsonEncode(payload), 200);
    });
    addTearDown(client.close);
    final repository = SocietyAdminAdminFilesRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );
    addTearDown(repository.close);

    final adminFolders = await repository.loadFolders('ADMIN');
    final residentFolders = await repository.loadFolders('RESIDENT');
    final units = await repository.loadUnits();
    final projectFolders = await repository.loadProjectFolders();
    final folderFiles = await repository.loadFolderFiles('folder-1');
    final unitFiles = await repository.loadUnitFiles('unit-1');
    final projectFiles = await repository.loadProjectFolderFiles(
      'project-folder-1',
    );

    expect(adminFolders.single.name, 'Policies');
    expect(residentFolders.single.fileCount, 1);
    expect(units.single.ownerName, 'Test Owner');
    expect(projectFolders.single.name, 'Guides');
    expect(folderFiles.single.fileName, 'building-guide.pdf');
    expect(unitFiles.single.id, 'file-1');
    expect(projectFiles.single.uploadedByName, 'Admin');
    expect(requests, hasLength(7));
    expect(requests.every((request) => request.method == 'GET'), isTrue);
  });

  test('downloads standard and project files through authenticated routes',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response.bytes(
        [37, 80, 68, 70, 45],
        200,
        headers: const {'content-type': 'application/pdf'},
      );
    });
    addTearDown(client.close);
    final repository = SocietyAdminAdminFilesRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );
    addTearDown(repository.close);

    final standard = await repository.downloadFile('file-1');
    final project = await repository.downloadFile(
      'project-file-2',
      projectFile: true,
    );

    expect(
      requests.map((request) => request.url.path),
      [
        '/api/admin-files/download/file-1',
        '/api/admin-files/haventria/download/project-file-2',
      ],
    );
    expect(requests.every((request) => request.method == 'GET'), isTrue);
    expect(
      requests
          .every((request) => request.url.queryParameters['inline'] == 'true'),
      isTrue,
    );
    expect(
      requests.every(
        (request) =>
            request.headers['Authorization'] == 'Bearer society-admin-token',
      ),
      isTrue,
    );
    expect(standard.contentType, 'application/pdf');
    expect(project.bytes, [37, 80, 68, 70, 45]);
  });
}

const _fileRecord = {
  'id': 'file-1',
  'fileName': 'building-guide.pdf',
  'fileUrl': 'https://files.example.test/building-guide.pdf',
  'description': 'Building guide',
  'uploadedByName': 'Admin',
  'createdAt': '2026-12-01T10:00:00.000Z',
};

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'society-admin-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'admin-profile',
          role: 'SOCIETY_ADMIN',
          label: 'Society Admin',
          sublabel: 'Society',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
