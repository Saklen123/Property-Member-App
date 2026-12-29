import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/core/state/selected_flat.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/auth/data/resident_profile_repository.dart';

void main() {
  group('ResidentProfile', () {
    test('uses the active assigned unit and actual profile photo', () {
      final profile = ResidentProfile.fromJson(
        userValue: {
          'name': 'Tarun Patel',
          'assignedUnits': [
            {
              'unitId': 'unit-1',
              'unitNumber': 'A-1201',
              'blockName': 'Tower 1',
              'unitCategory': 'FLAT',
              'societyName': 'Jinanam Residency',
              'residentType': 'OWNER',
            },
            {
              'unitId': 'unit-2',
              'unitNumber': 'B-204',
              'blockName': 'Tower 2',
              'unitCategory': 'FLAT',
              'societyName': 'Jinanam Residency',
              'residentType': 'TENANT',
            },
          ],
        },
        profileValue: {
          'name': 'Tarun Patel',
          'profilePhotoUrl': 'https://images.example.com/profile.jpg',
        },
        activeUnitId: 'unit-2',
      );

      expect(profile.name, 'Tarun Patel');
      expect(profile.photoUrl, 'https://images.example.com/profile.jpg');
      expect(profile.unitSummary, 'Tower 2 • Unit B-204');
      expect(profile.membershipType, 'TENANT');

      profile.applyToHeader();
      expect(SelectedFlat.residentName.value, 'Tarun Patel');
      expect(SelectedFlat.flat.value, 'B-204');
      expect(SelectedFlat.unitSummary.value, 'Tower 2 • Unit B-204');
      expect(
        SelectedFlat.profilePhotoUrl.value,
        'https://images.example.com/profile.jpg',
      );
    });

    test('does not substitute a sample unit when none is assigned', () {
      final profile = ResidentProfile.fromJson(
        userValue: {'name': 'Resident', 'assignedUnits': []},
        profileValue: {'name': 'Resident', 'profilePhotoUrl': null},
        activeUnitId: null,
      );

      expect(profile.unitNumber, isNull);
      expect(profile.unitSummary, 'Unit details unavailable');

      profile.applyToHeader();
      expect(SelectedFlat.flat.value, isEmpty);
      expect(SelectedFlat.unitSummary.value, 'Unit details unavailable');
    });

    test('rejects invalid current user and assigned-unit payloads', () {
      expect(
        () => ResidentProfile.fromJson(
          userValue: {'name': 'Resident'},
          profileValue: {'profilePhotoUrl': null},
          activeUnitId: null,
        ),
        throwsFormatException,
      );
      expect(
        () => ResidentProfile.fromJson(
          userValue: {
            'name': 'Resident',
            'assignedUnits': [
              {'unitId': 'unit-1'},
            ],
          },
          profileValue: {'profilePhotoUrl': null},
          activeUnitId: 'unit-1',
        ),
        throwsFormatException,
      );
    });
  });

  group('ResidentProfileRepository', () {
    test('surfaces errors from the authenticated user API', () async {
      final client = MockClient((request) async => http.Response(
            jsonEncode({'message': 'Current user unavailable'}),
            503,
          ));
      final repository = ResidentProfileRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await expectLater(
        repository.load(),
        throwsA(isA<ResidentProfileException>()),
      );
      client.close();
    });

    test('loads resident details from auth/me without calling auth/profile',
        () async {
      final requestedPaths = <String>[];
      final client = MockClient((request) async {
        requestedPaths.add(request.url.path);
        if (request.url.path == '/api/auth/me') {
          return http.Response(
            jsonEncode({
              'name': 'Jamie Resident',
              'profilePhotoUrl': 'https://images.example.com/jamie.jpg',
              'assignedUnits': [
                {
                  'unitId': 'unit-1',
                  'unitNumber': 'A-101',
                  'blockName': 'Tower A',
                  'unitCategory': 'FLAT',
                  'societyName': 'Jinanam Residency',
                },
              ],
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });
      final repository = ResidentProfileRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final profile = await repository.load();

      expect(profile.photoUrl, 'https://images.example.com/jamie.jpg');
      expect(SelectedFlat.profilePhotoUrl.value,
          'https://images.example.com/jamie.jpg');
      expect(requestedPaths, ['/api/auth/me']);
      client.close();
    });

    test('uploads a profile image through the resident profile-photo API',
        () async {
      final directory = await Directory.systemTemp.createTemp('profile-photo');
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      final photo = File('${directory.path}/resident.jpg');
      await photo.writeAsBytes([1, 2, 3]);
      String? multipartBody;
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/me/profile-photo');
        expect(request.headers['authorization'], 'Bearer access-token');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        multipartBody = request.body;
        return http.Response(
          jsonEncode({
            'profilePhotoUrl': 'https://images.example.com/new-photo.jpg',
          }),
          200,
        );
      });
      final repository = ResidentProfileRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      final photoUrl = await repository.uploadProfilePhoto(
        _TestPlatformFile(
          name: 'resident.jpg',
          path: photo.path,
          size: await photo.length(),
        ),
      );

      expect(photoUrl, 'https://images.example.com/new-photo.jpg');
      expect(multipartBody, contains('name="file"; filename="resident.jpg"'));
      expect(SelectedFlat.profilePhotoUrl.value, photoUrl);
      client.close();
    });

    test('removes the profile photo through the resident profile-photo API',
        () async {
      SelectedFlat.profilePhotoUrl.value =
          'https://images.example.com/old-photo.jpg';
      final client = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, '/api/me/profile-photo');
        expect(request.headers['authorization'], 'Bearer access-token');
        return http.Response(jsonEncode({'profilePhotoUrl': null}), 200);
      });
      final repository = ResidentProfileRepository(
        client: client,
        sessionStore: _MemorySessionStore(_residentSession()),
        baseUrl: Uri.parse('https://api.example.test/api'),
      );

      await repository.removeProfilePhoto();

      expect(SelectedFlat.profilePhotoUrl.value, isNull);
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

class _MemorySessionStore implements AuthSessionStore {
  const _MemorySessionStore(this.session);

  final AuthSession session;

  @override
  Future<void> save(AuthSession value) async {}

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}
}

base class _TestPlatformFile extends PlatformFile {
  _TestPlatformFile({
    required this.name,
    required String path,
    required this.size,
  }) : uri = Uri.file(path);

  @override
  final String name;

  @override
  final Uri uri;

  final int size;

  @override
  XFile get xFile => XFile(uri.toFilePath());

  @override
  int? lengthSync() => size;

  @override
  Future<int?> length() async => size;

  @override
  Future<Uint8List> readAsBytes() => xFile.readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() => xFile.openRead();
}
