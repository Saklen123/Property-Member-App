import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/ads/data/society_admin_ads_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/presentation/pages/society_admin_home_page.dart';
import 'package:jinanam_property_member/features/society_admin/profile/data/society_admin_profile_repository.dart';

void main() {
  testWidgets('shows project switching in Society Admin More', (tester) async {
    final client = _profileClient();
    addTearDown(client.close);
    final sessionStore = _SessionStore();
    final profileRepository = SocietyAdminProfileRepository(
      sessionStore: sessionStore,
      api: SocietyAdminApi(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
      uploadClient: client,
    );
    addTearDown(profileRepository.close);
    final adsRepository = SocietyAdminAdsRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: sessionStore,
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHomePage(
          profileRepository: profileRepository,
          adsRepository: adsRepository,
        ),
      ),
    );

    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();

    expect(find.text('Switch Project'), findsOneWidget);
    expect(
      find.text('Choose another assigned society'),
      findsOneWidget,
    );
  });
}

MockClient _profileClient() => MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/api/auth/me') {
        return http.Response(
          jsonEncode({
            'id': 'user-1',
            'name': 'Tarun Admin',
            'email': 'admin@example.com',
            'phone': '1234567890',
            'role': 'SOCIETY_ADMIN',
          }),
          200,
        );
      }
      if (request.method == 'GET' && request.url.path == '/api/ads') {
        return http.Response('[]', 200);
      }
      return http.Response('', 404);
    });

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
