import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/pets/data/pet_agreement_repository.dart';

void main() {
  test('loads versions, acceptance report, and draft management endpoints',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/pet-agreement/versions' &&
          request.method == 'GET') {
        return http.Response(jsonEncode([_version]), 200);
      }
      if (request.url.path == '/api/pet-agreement/report/acceptance') {
        return http.Response(jsonEncode([_acceptance]), 200);
      }
      return http.Response('{}', 200);
    });
    final repository = PetAgreementRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    final versions = await repository.loadVersions();
    final report = await repository.loadAcceptanceReport('agreement-1');
    await repository.createDraft(
      version: '2.0',
      title: 'Updated terms',
      agreementText: '<p>New agreement</p>',
    );
    await repository.updateDraft(
      version: '2.0',
      title: 'Updated terms',
      agreementText: '<p>New agreement</p>',
    );
    await repository.publishDraft();
    await repository.deleteVersion('old-version');

    expect(versions.single.isActive, isTrue);
    expect(report.single.memberName, 'Anita Rao');
    expect(report.single.status, 'Accepted');
    expect(requests[1].url.queryParameters, {'versionId': 'agreement-1'});
    expect(requests[2].method, 'POST');
    expect(requests[3].method, 'PATCH');
    expect(requests[4].url.path, '/api/pet-agreement/versions/draft/publish');
    expect(requests[5].method, 'DELETE');
    expect(
      requests[5].url.path,
      '/api/pet-agreement/versions/old-version',
    );
  });
}

const _version = {
  'id': 'agreement-1',
  'version': '1.0',
  'title': 'Pet terms',
  'agreementText': '<p>Keep pets safe.</p>',
  'status': 'ACTIVE',
  'acceptanceCount': 2,
  'publishedAt': '2026-12-01T10:00:00.000Z',
  'publishedByName': 'Admin',
  'publishedByRole': 'SOCIETY_ADMIN',
};

const _acceptance = {
  'userId': 'user-1',
  'memberName': 'Anita Rao',
  'memberType': 'OWNER',
  'unitId': 'unit-1',
  'unitNumber': '101',
  'unitLabel': 'A-101',
  'status': 'Accepted',
  'blockName': 'Block A',
  'unitCategory': 'RESIDENTIAL',
  'acceptedAt': '2026-12-01T10:00:00.000Z',
};

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'admin-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'admin',
          role: 'SOCIETY_ADMIN',
          label: 'Admin',
          sublabel: 'Society',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
