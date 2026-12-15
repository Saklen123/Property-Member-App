import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/ads/data/society_admin_ads_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  test('loads all ad sections through read-only endpoints', () async {
    final sections = <String>{};
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      final section = request.url.queryParameters['section'];
      expect(section, isNotNull);
      sections.add(section!);
      return http.Response(jsonEncode([_banner(section)]), 200);
    });
    addTearDown(client.close);
    final repository = SocietyAdminAdsRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadData();

    expect(sections, {'ADMIN', 'MEMBER', 'POPUP'});
    expect(data.admin.single.title, 'Admin notice');
    expect(data.member.single.section, 'MEMBER');
    expect(data.popup.single.popupOrder, 2);
  });
}

Map<String, Object?> _banner(String section) => {
      'id': 'banner-$section',
      'title': section == 'ADMIN' ? 'Admin notice' : '$section notice',
      'imageUrl': 'https://files.example.com/banner.png',
      'linkUrl': 'https://example.com',
      'expiresAt': null,
      'status': 'ACTIVE',
      'section': section,
      'showInPopup': section == 'MEMBER',
      'popupOrder': 2,
      'createdByName': 'Admin',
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
