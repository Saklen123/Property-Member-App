import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/pets/data/society_admin_pets_repository.dart';

void main() {
  test('loads society-wide registered pets through the Society Admin API',
      () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/pets');
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      return http.Response(jsonEncode([_petJson]), 200);
    });
    addTearDown(client.close);
    final repository = SocietyAdminPetsRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final pets = await repository.loadPets();

    expect(pets.single.pet.name, 'Bella');
    expect(pets.single.ownerName, 'Anita Rao');
    expect(pets.single.residenceAddress, 'JiNANAM A-101');
  });
}

const _petJson = {
  'id': 'pet-1',
  'unitId': 'unit-1',
  'name': 'Bella',
  'breed': 'Labrador',
  'species': 'Dog',
  'color': 'Golden',
  'gender': 'FEMALE',
  'dob': '2024-01-01',
  'vaccinated': true,
  'info': null,
  'photoUrl': null,
  'vaccinationCertUrl': null,
  'adoptionCertUrl': null,
  'neuterCertUrl': null,
  'ownerName': 'Anita Rao',
  'residenceAddress': 'JiNANAM A-101',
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
