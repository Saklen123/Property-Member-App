import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/staff_manager/data/society_admin_staff_manager_repository.dart';
import 'package:jinanam_property_member/features/society_admin/staff_manager/data/staff_manager_models.dart';

void main() {
  test('loads category-scoped staff using Society Admin authorization',
      () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/staff-manager/members');
      expect(request.url.queryParameters['category'], 'SITE_STAFF');
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      return http.Response(jsonEncode([_staffJson()]), 200);
    });
    addTearDown(client.close);
    final repository = SocietyAdminStaffManagerRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final staff = await repository.loadMembers(
      SocietyAdminStaffCategory.siteStaff,
    );

    expect(staff.single.name, 'Anita Rao');
    expect(staff.single.code, 'S001');
    expect(staff.single.status, SocietyAdminStaffStatus.active);
  });

  test('creates and updates staff through the existing API endpoints',
      () async {
    final methods = <String>[];
    final paths = <String>[];
    final client = MockClient((request) async {
      methods.add(request.method);
      paths.add(request.url.path);
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      expect(jsonDecode(request.body), {
        'name': 'Anita Rao',
        'category': 'SITE_STAFF',
      });
      return http.Response('{}', 200);
    });
    addTearDown(client.close);
    final repository = SocietyAdminStaffManagerRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    await repository.saveMember(
      values: const {'name': 'Anita Rao', 'category': 'SITE_STAFF'},
    );
    await repository.saveMember(
      id: 'staff-1',
      values: const {'name': 'Anita Rao', 'category': 'SITE_STAFF'},
    );

    expect(methods, ['POST', 'PATCH']);
    expect(paths, [
      '/api/staff-manager/members',
      '/api/staff-manager/members/staff-1',
    ]);
  });
}

Map<String, Object?> _staffJson() => {
      'id': 'staff-1',
      'code': 'S001',
      'name': 'Anita Rao',
      'category': 'SITE_STAFF',
      'status': 'ACTIVE',
      'employmentType': 'PERMANENT',
      'startDate': '2025-01-15',
      'documentCount': 0,
      'dateOfBirth': '1990-06-10',
      'designation': 'Security',
      'department': 'Operations',
      'phone': '+919876543210',
      'unitIds': [],
      'unitNumbers': [],
      'unitBlockNames': [],
      'shiftNames': [],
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
