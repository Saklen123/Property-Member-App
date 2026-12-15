import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/emergency_contacts/data/emergency_contacts_repository.dart';

void main() {
  test('loads resident emergency contacts in the server order', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/emergency-contacts/resident');
      expect(request.headers['Authorization'], 'Bearer resident-token');
      return http.Response(
        jsonEncode([
          {
            'id': 'contact-1',
            'name': 'Security Desk',
            'description': 'Available around the clock',
            'number': '+91 98765 43210',
            'alternateNumber': '01123456789',
            'sortOrder': 0,
            'createdAt': '2026-12-01T10:00:00.000Z',
            'updatedAt': '2026-12-01T10:00:00.000Z',
          },
        ]),
        200,
      );
    });
    addTearDown(client.close);
    final repository = ResidentEmergencyContactsRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

    final contacts = await repository.loadContacts();

    expect(contacts, hasLength(1));
    expect(contacts.single.name, 'Security Desk');
    expect(contacts.single.number, '+91 98765 43210');
    expect(contacts.single.alternateNumber, '01123456789');
  });
}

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
