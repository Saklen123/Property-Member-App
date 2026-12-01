import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/enquiry/data/enquiry_portal_repository.dart';

void main() {
  group('EnquiryPortalRepository', () {
    test('loads active projects from the public projects endpoint', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/public/projects');
        expect(request.url.queryParameters['status'], 'Active');
        return http.Response(
          jsonEncode([
            {
              'id': 'project-1',
              'name': 'Green Valley',
              'city': 'Pune',
              'tagline': 'Homes for modern living',
              'description': 'A residential community.',
              'highlights': ['Pool', 'Gym'],
              'coverImageUrl': 'https://cdn.example.com/cover.jpg',
              'galleryImageUrls': ['https://cdn.example.com/gallery.jpg'],
              'websiteUrl': 'https://example.com',
              'status': 'Active',
              'createdAt': '2026-10-10T00:00:00.000Z',
              'updatedAt': '2026-10-12T00:00:00.000Z',
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final projects = await repository.loadActiveProjects();

      expect(projects.single.name, 'Green Valley');
      expect(projects.single.highlights, ['Pool', 'Gym']);
      expect(projects.single.createdAt?.day, 10);
    });

    test('registers new enquiries and stores their authenticated session',
        () async {
      final sessionStore = _MemorySessionStore();
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/register-enquiry');
        expect(
          jsonDecode(request.body),
          {
            'fullName': 'Alex Resident',
            'phone': '+91 9876543210',
            'email': 'alex@example.com',
            'password': 'password-123',
            'selectedProjectIds': ['project-1', 'project-2'],
            'source': 'signup_enquiry',
          },
        );
        return http.Response(
          jsonEncode({
            'accessToken': 'enquiry-access',
            'refreshToken': 'enquiry-refresh',
            'role': 'NEW_ENQUIRY',
            'name': 'Alex Resident',
            'email': 'alex@example.com',
          }),
          201,
        );
      });
      addTearDown(client.close);
      final repository = EnquiryPortalRepository(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final session = await repository.registerEnquiry(
        fullName: ' Alex Resident ',
        phone: '+91 9876543210',
        email: ' Alex@Example.com ',
        selectedProjectIds: const ['project-1', 'project-2'],
        password: 'password-123',
      );

      expect(session.accessToken, 'enquiry-access');
      expect(session.profile.family, AuthRoleFamily.enquiry);
      expect((await sessionStore.read())?.refreshToken, 'enquiry-refresh');
    });

    test('loads the enquiry name from the authenticated profile', () async {
      final sessionStore = _MemorySessionStore()
        ..session = const AuthSession(
          accessToken: 'enquiry-access',
          refreshToken: 'enquiry-refresh',
          profile: AuthProfile(
            key: 'enquiry:alex@example.com',
            role: 'NEW_ENQUIRY',
            label: 'Alex Resident',
            sublabel: 'Ongoing projects',
          ),
          requiresPasswordChange: false,
        );
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/auth/me');
        expect(request.headers['Authorization'], 'Bearer enquiry-access');
        return http.Response(
          jsonEncode({
            'id': 'user-1',
            'name': 'Alex Resident',
            'email': 'alex@example.com',
            'role': 'NEW_ENQUIRY',
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = EnquiryPortalRepository(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      expect(await repository.loadEnquiryUserName(), 'Alex Resident');
    });

    test('surfaces errors from enquiry registration', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'An account with this email already exists.'}),
          409,
        ),
      );
      addTearDown(client.close);
      final repository = _repository(client);

      await expectLater(
        repository.registerEnquiry(
          fullName: 'Alex Resident',
          phone: '+91 9876543210',
          email: 'alex@example.com',
          selectedProjectIds: const ['project-1'],
          password: 'password-123',
        ),
        throwsA(
          isA<EnquiryPortalException>().having(
            (error) => error.message,
            'message',
            'An account with this email already exists.',
          ),
        ),
      );
    });
  });
}

EnquiryPortalRepository _repository(http.Client client) =>
    EnquiryPortalRepository(
      client: client,
      sessionStore: _MemorySessionStore(),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

class _MemorySessionStore implements AuthSessionStore {
  AuthSession? session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> save(AuthSession session) async {
    this.session = session;
  }

  @override
  Future<void> clear() async {
    session = null;
  }
}
