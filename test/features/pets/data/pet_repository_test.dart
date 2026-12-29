import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/pets/data/pet_models.dart';
import 'package:jinanam_property_member/features/pets/data/pet_repository.dart';

void main() {
  group('PetRepository', () {
    test('loads the resident active unit and its pets', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/me/unit-details');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(
          jsonEncode({
            'unit': {
              'id': 'unit-1',
              'number': '101',
              'blockName': 'Block A',
              'unitCategory': 'RESIDENTIAL',
            },
            'members': [
              {'name': 'Ramesh Verma', 'type': 'TENANT'},
            ],
            'pets': [_petJson()],
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = PetRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final result = await repository.loadMyPets();

      expect(result.unitId, 'unit-1');
      expect(result.unitLabel, 'Block A · Unit 101');
      expect(result.members.single.name, 'Ramesh Verma');
      expect(result.members.single.type, 'TENANT');
      expect(result.pets.single.name, 'Milo');
      expect(result.pets.single.vaccinated, isTrue);
      expect(result.pets.single.photoPublicId, 'pet/photo/milo');
    });

    test('loads and accepts the current agreement for a specific unit',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'enablePetOption': true,
              'hasPublishedAgreement': true,
              'acceptedCurrentVersion': false,
              'hasPreviouslyAcceptedOlderVersion': false,
              'agreementVersionId': 'agreement-1',
              'agreementVersion': '2.0',
              'agreementTitle': 'Pet Ownership Agreement',
              'agreementHtml': '<p>Keep pets safe.</p>',
              'acceptedAt': null,
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'acceptedAt': '2026-12-01T10:00:00.000Z'}),
          201,
        );
      });
      addTearDown(client.close);
      final repository = PetRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final status = await repository.loadPetAgreementStatus(unitId: 'unit-1');
      final acceptedAt = await repository.acceptPetAgreement(
        unitId: 'unit-1',
        agreementVersion: status.agreementVersion!,
        agreementVersionId: status.agreementVersionId!,
      );

      expect(requests.map((request) => request.method), ['GET', 'POST']);
      expect(requests.first.url.path, '/api/pet-agreement/status');
      expect(requests.first.url.queryParameters, {'unitId': 'unit-1'});
      expect(requests.last.url.path, '/api/pet-agreement/accept');
      expect(jsonDecode(requests.last.body), {
        'acknowledged': true,
        'agreementVersion': '2.0',
        'agreementVersionId': 'agreement-1',
        'unitId': 'unit-1',
      });
      expect(status.agreementHtml, '<p>Keep pets safe.</p>');
      expect(acceptedAt, '2026-12-01T10:00:00.000Z');
    });

    test('creates a pet using the unit from resident details', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(jsonEncode(_petJson()), 201);
      });
      addTearDown(client.close);
      final repository = PetRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final pet = await repository.createPet(
        unitId: 'unit-1',
        input: _formInput(),
      );

      expect(pet.id, 'pet-1');
      expect(capturedRequest.method, 'POST');
      expect(capturedRequest.url.path, '/api/pets');
      expect(jsonDecode(capturedRequest.body), {
        'unitId': 'unit-1',
        'name': 'Milo',
        'species': 'Dog',
        'breed': 'Labrador',
        'color': 'Golden',
        'gender': 'MALE',
        'dob': '2022-05-10',
        'vaccinated': true,
        'info': 'Friendly dog',
        'photoUrl': null,
        'photoPublicId': null,
        'vaccinationCertUrl': null,
        'vaccinationCertPublicId': null,
        'adoptionCertUrl': null,
        'adoptionCertPublicId': null,
        'neuterCertUrl': null,
        'neuterCertPublicId': null,
      });
    });

    test('updates pets and preserves existing document URLs', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(jsonEncode(_petJson()), 200);
      });
      addTearDown(client.close);
      final repository = PetRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await repository.updatePet(
        existingPet: ResidentPet.fromJson(_petJson()),
        input: _formInput(name: 'Milo Updated'),
      );

      expect(capturedRequest.method, 'PATCH');
      expect(capturedRequest.url.path, '/api/pets/pet-1');
      final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      expect(body['name'], 'Milo Updated');
      expect(body.containsKey('unitId'), isFalse);
      expect(body['photoUrl'], 'https://files.example.com/milo.jpg');
      expect(body['photoPublicId'], 'pet/photo/milo');
      expect(
        body['vaccinationCertUrl'],
        'https://files.example.com/milo-vaccination.pdf',
      );
      expect(
        body['vaccinationCertPublicId'],
        'pet/vaccination/milo',
      );
    });

    test('uploads pet images using a signed resident upload request', () async {
      final file = File(
        '${Directory.systemTemp.path}/pet-photo-${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await file.writeAsBytes([1, 2, 3]);
      addTearDown(() async {
        if (await file.exists()) await file.delete();
      });

      var sawSignedRequest = false;
      var sawCloudinaryUpload = false;
      final client = MockClient((request) async {
        if (request.url.path == '/api/uploads/sign') {
          sawSignedRequest = true;
          expect(request.method, 'POST');
          expect(
            request.url.queryParameters['folder'],
            'haventria/pets/photo',
          );
          expect(request.headers['Authorization'], 'Bearer resident-token');
          return http.Response(
            jsonEncode({
              'cloudName': 'demo',
              'apiKey': '123',
              'timestamp': 123456,
              'signature': 'signed',
              'folder': 'haventria/pets/photo',
            }),
            200,
          );
        }
        if (request.url.host == 'api.cloudinary.com') {
          sawCloudinaryUpload = true;
          expect(request.url.path, '/v1_1/demo/image/upload');
          return http.Response(
            jsonEncode({
              'secure_url': 'https://files.example.com/milo.jpg',
              'public_id': 'pet/photo/milo',
            }),
            200,
          );
        }
        expect(request.url.path, '/api/pets');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['photoUrl'], 'https://files.example.com/milo.jpg');
        expect(body['photoPublicId'], 'pet/photo/milo');
        return http.Response(jsonEncode(_petJson()), 201);
      });
      addTearDown(client.close);
      final repository = PetRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await repository.createPet(
        unitId: 'unit-1',
        input: _formInput(
          photo: PetUploadFile(
            name: file.uri.pathSegments.last,
            length: () => file.length(),
            openRead: () => file.openRead(),
          ),
        ),
      );

      expect(sawSignedRequest, isTrue);
      expect(sawCloudinaryUpload, isTrue);
    });

    test('rejects non-resident sessions before making a request', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = PetRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyPets(),
        throwsA(
          isA<PetManagementException>().having(
            (error) => error.message,
            'message',
            'Manage Pets is available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });
  });
}

Map<String, Object?> _petJson() => {
      'id': 'pet-1',
      'unitId': 'unit-1',
      'name': 'Milo',
      'breed': 'Labrador',
      'species': 'Dog',
      'color': 'Golden',
      'gender': 'MALE',
      'dob': '2022-05-10',
      'vaccinated': true,
      'info': 'Friendly dog',
      'photoUrl': 'https://files.example.com/milo.jpg',
      'photoPublicId': 'pet/photo/milo',
      'vaccinationCertUrl': 'https://files.example.com/milo-vaccination.pdf',
      'vaccinationCertPublicId': 'pet/vaccination/milo',
      'adoptionCertUrl': null,
      'adoptionCertPublicId': null,
      'neuterCertUrl': null,
      'neuterCertPublicId': null,
    };

PetFormInput _formInput({
  String name = 'Milo',
  PetUploadFile? photo,
}) =>
    PetFormInput(
      name: name,
      species: 'Dog',
      breed: 'Labrador',
      color: 'Golden',
      gender: 'MALE',
      dob: '2022-05-10',
      vaccinated: true,
      info: 'Friendly dog',
      photo: photo,
    );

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
