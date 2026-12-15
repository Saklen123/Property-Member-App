import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/profile/data/society_admin_profile_repository.dart';

void main() {
  test('uploads a profile image with the signed Cloudinary flow', () async {
    final file = File(
      '${Directory.systemTemp.path}/society-admin-photo-${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes([1, 2, 3]);
    addTearDown(() async {
      if (await file.exists()) await file.delete();
    });

    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/uploads/sign') {
        expect(request.method, 'POST');
        expect(
          request.url.queryParameters['folder'],
          'haventria/users/profile-photos',
        );
        expect(request.headers['authorization'], 'Bearer society-admin-token');
        return http.Response(
          jsonEncode({
            'cloudName': 'demo',
            'apiKey': '123',
            'timestamp': 123456,
            'signature': 'signed',
            'folder': 'haventria/users/profile-photos',
          }),
          200,
        );
      }
      if (request.url.host == 'api.cloudinary.com') {
        expect(request.method, 'POST');
        expect(request.url.path, '/v1_1/demo/image/upload');
        return http.Response(
          jsonEncode({
            'secure_url': 'https://images.example.test/admin.png',
          }),
          200,
        );
      }
      if (request.url.path == '/api/auth/profile/photo') {
        expect(request.method, 'PUT');
        expect(request.headers['authorization'], 'Bearer society-admin-token');
        expect(
          jsonDecode(request.body),
          {'photoUrl': 'https://images.example.test/admin.png'},
        );
        return http.Response(
          jsonEncode({
            'profilePhotoUrl': 'https://images.example.test/admin.png',
          }),
          200,
        );
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final sessionStore = _SessionStore();
    final repository = SocietyAdminProfileRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
      sessionStore: sessionStore,
      uploadClient: client,
    );
    addTearDown(repository.close);

    final url = await repository.uploadProfilePhoto(
      _TestPlatformFile(file),
    );

    expect(url, 'https://images.example.test/admin.png');
    expect(
      requests.map((request) => request.url.host),
      ['api.example.test', 'api.cloudinary.com', 'api.example.test'],
    );
  });

  test('loads the signed-in profile and changes password via authenticated API',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      expect(request.headers['authorization'], 'Bearer society-admin-token');
      if (request.method == 'GET' && request.url.path == '/api/auth/me') {
        return http.Response(
          jsonEncode({
            'id': 'user-1',
            'name': 'Tarun Admin',
            'email': 'admin@example.com',
            'phone': '1234567890',
            'role': 'SOCIETY_ADMIN',
            'profilePhotoUrl': 'https://images.example.test/admin.png',
          }),
          200,
        );
      }
      if (request.method == 'PUT' &&
          request.url.path == '/api/auth/change-password') {
        expect(
          jsonDecode(request.body),
          {
            'oldPassword': 'old-password',
            'newPassword': 'new-password',
          },
        );
        return http.Response(jsonEncode({'success': true}), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final sessionStore = _SessionStore();
    final repository = SocietyAdminProfileRepository(
      sessionStore: sessionStore,
      api: SocietyAdminApi(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );
    addTearDown(repository.close);

    final profile = await repository.load();
    await repository.changePassword(
      currentPassword: 'old-password',
      newPassword: 'new-password',
    );

    expect(profile.name, 'Tarun Admin');
    expect(profile.buildingName, 'Maple Residency');
    expect(profile.email, 'admin@example.com');
    expect(profile.phone, '1234567890');
    expect(profile.role, 'SOCIETY_ADMIN');
    expect(profile.profilePhotoUrl, 'https://images.example.test/admin.png');
    expect(requests.map((request) => request.method), ['GET', 'PUT']);
  });
}

final class _TestPlatformFile extends PlatformFile {
  _TestPlatformFile(this._file);

  final File _file;

  @override
  String get name => _file.uri.pathSegments.last;

  @override
  Uri get uri => _file.uri;

  @override
  XFile get xFile => XFile(_file.path);

  @override
  int? lengthSync() => _file.lengthSync();

  @override
  Future<int?> length() => _file.length();

  @override
  Future<Uint8List> readAsBytes() => _file.readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() =>
      _file.openRead().map(Uint8List.fromList);
}

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'society-admin-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'admin-profile',
          role: 'SOCIETY_ADMIN',
          label: 'Maple Residency',
          sublabel: 'Society',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
