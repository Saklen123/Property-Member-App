import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/community_forms/data/community_forms_repository.dart';

void main() {
  group('CommunityFormsRepository', () {
    test('loads forms to fill and forms already submitted', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.path,
          '/api/community-forms/resident/my-forms',
        );
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(
          jsonEncode({
            'toFill': [
              {
                'form': _formJson(id: 'form-1', title: 'Visitor details'),
                'questions': [
                  {
                    'id': 'question-2',
                    'formId': 'form-1',
                    'sortOrder': 1,
                    'type': 'DROPDOWN',
                    'label': 'Visit type',
                    'required': true,
                    'options': ['Personal', 'Delivery'],
                  },
                  {
                    'id': 'question-1',
                    'formId': 'form-1',
                    'sortOrder': 0,
                    'type': 'SHORT_TEXT',
                    'label': 'Your name',
                    'required': true,
                    'options': <String>[],
                  },
                ],
              }
            ],
            'submitted': [
              {
                'form': _formJson(
                  id: 'form-2',
                  title: 'Parking registration',
                ),
                'submittedAt': '2026-10-12T10:00:00.000Z',
              }
            ],
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = CommunityFormsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final result = await repository.loadMyForms();

      expect(result.toFill.single.form.title, 'Visitor details');
      expect(
        result.toFill.single.questions.map((question) => question.sortOrder),
        [0, 1],
      );
      expect(result.submitted.single.form.title, 'Parking registration');
      expect(result.submitted.single.submittedAt.year, 2026);
    });

    test('submits only the answer payload for the chosen form', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/community-forms/form-1/submit');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        expect(jsonDecode(request.body), {
          'answers': [
            {'questionId': 'question-1', 'value': 'Tarun'},
            {
              'questionId': 'question-2',
              'value': ['Owner', 'Resident'],
            },
          ],
        });
        return http.Response(jsonEncode({'id': 'response-1'}), 201);
      });
      addTearDown(client.close);
      final repository = CommunityFormsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await repository.submitForm(
        formId: 'form-1',
        answers: [
          {'questionId': 'question-1', 'value': 'Tarun'},
          {
            'questionId': 'question-2',
            'value': ['Owner', 'Resident'],
          },
        ],
      );
    });

    test('rejects non-resident sessions before making a request', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = CommunityFormsRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyForms(),
        throwsA(
          isA<CommunityFormsException>().having(
            (error) => error.message,
            'message',
            'Community forms are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('uploads file answers through the signed Cloudinary folder', () async {
      var sawSignatureRequest = false;
      var sawCloudinaryUpload = false;
      final client = MockClient((request) async {
        if (request.url.path == '/api/uploads/sign') {
          sawSignatureRequest = true;
          expect(request.method, 'POST');
          expect(
            request.url.queryParameters['folder'],
            'haventria/community-forms/answers',
          );
          expect(request.headers['Authorization'], 'Bearer resident-token');
          return http.Response(
            jsonEncode({
              'cloudName': 'demo',
              'apiKey': '123',
              'timestamp': 123456,
              'signature': 'signed',
              'folder': 'haventria/community-forms/answers',
            }),
            200,
          );
        }
        expect(request.url.host, 'api.cloudinary.com');
        sawCloudinaryUpload = true;
        expect(request.url.path, '/v1_1/demo/raw/upload');
        return http.Response(
          jsonEncode({'secure_url': 'https://files.example.com/form.pdf'}),
          200,
        );
      });
      addTearDown(client.close);
      final repository = CommunityFormsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final url = await repository.uploadAnswerFile(
        CommunityFormUploadFile(
          name: 'form.pdf',
          length: () async => 3,
          openRead: () => Stream.value([1, 2, 3]),
        ),
      );

      expect(sawSignatureRequest, isTrue);
      expect(sawCloudinaryUpload, isTrue);
      expect(url, 'https://files.example.com/form.pdf');
    });
  });
}

Map<String, Object?> _formJson({
  required String id,
  required String title,
}) =>
    {
      'id': id,
      'title': title,
      'description': 'Please complete this form.',
      'audience': 'EVERYONE',
      'status': 'PUBLISHED',
      'expiresAt': '2026-12-01T10:00:00.000Z',
      'createdByUserId': 'user-1',
      'createdByName': 'Property Manager',
      'publishedAt': '2026-10-01T09:00:00.000Z',
      'createdAt': '2026-10-01T09:00:00.000Z',
      'updatedAt': '2026-10-01T09:00:00.000Z',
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
