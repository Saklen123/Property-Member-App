import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/community_forms/data/society_admin_community_forms_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  test('loads forms, details, responses, and reference documents', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      paths.add(request.url.path);
      if (request.url.path.endsWith('/community-forms/documents/all')) {
        return http.Response(jsonEncode([_document]), 200);
      }
      if (request.url.path.endsWith('/community-forms/form-1/responses')) {
        return http.Response(jsonEncode([_response]), 200);
      }
      if (request.url.path.endsWith('/community-forms/form-1')) {
        return http.Response(jsonEncode(_details), 200);
      }
      if (request.url.path.endsWith('/community-forms')) {
        return http.Response(jsonEncode([_form]), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminCommunityFormsRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadData();
    final details = await repository.loadFormDetails('form-1');
    final responses = await repository.loadResponses('form-1');

    expect(paths.toSet(), {
      '/api/community-forms',
      '/api/community-forms/documents/all',
      '/api/community-forms/form-1',
      '/api/community-forms/form-1/responses',
    });
    expect(data.forms.single.title, 'Move-in checklist');
    expect(data.documents.single.label, 'Move-in guide');
    expect(details.questions.single.label, 'Expected move date');
    expect(responses.single.unitLabel, 'A-101');
    expect(responses.single.answers.single.value, '2026-12-20');
  });
}

const _form = {
  'id': 'form-1',
  'title': 'Move-in checklist',
  'description': 'Please complete before moving in.',
  'audience': 'EVERYONE',
  'status': 'PUBLISHED',
  'expiresAt': null,
};

const _details = {
  'form': _form,
  'questions': [
    {
      'id': 'question-1',
      'formId': 'form-1',
      'sortOrder': 0,
      'type': 'SHORT_TEXT',
      'label': 'Expected move date',
      'required': true,
      'options': [],
    },
  ],
};

const _document = {
  'id': 'document-1',
  'label': 'Move-in guide',
  'fileUrl': 'https://files.example.com/move-in.pdf',
  'uploadedByName': 'Admin',
  'createdAt': '2026-11-20T10:00:00.000Z',
};

const _response = {
  'id': 'response-1',
  'unitId': 'unit-1',
  'unitLabel': 'A-101',
  'submittedByName': 'Resident One',
  'submittedAt': '2026-12-01T10:00:00.000Z',
  'answers': [
    {
      'questionId': 'question-1',
      'label': 'Expected move date',
      'type': 'SHORT_TEXT',
      'value': '2026-12-20',
    },
  ],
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
