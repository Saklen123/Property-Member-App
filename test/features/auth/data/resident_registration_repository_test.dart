import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/resident_registration_repository.dart';

void main() {
  group('ResidentRegistrationRepository', () {
    test('loads active societies from the public endpoint', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/auth/register/societies');
        expect(request.headers['Authorization'], isNull);
        return http.Response(
          jsonEncode([
            {'id': 'society-1', 'name': 'Jinanam Residency'},
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final societies = await repository.loadSocieties();

      expect(societies.single.id, 'society-1');
      expect(societies.single.name, 'Jinanam Residency');
    });

    test('loads all units and formats their labels', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/auth/register/units');
        expect(request.url.queryParameters['societyId'], 'society & one');
        return http.Response(
          jsonEncode([
            {
              'id': 'unit-1',
              'number': 'A-101',
              'displayName': null,
              'unitCategory': 'FLAT',
              'blockName': 'Wing A',
              'occupied': false,
            },
            {
              'id': 'unit-2',
              'number': 'A-102',
              'displayName': null,
              'unitCategory': 'FLAT',
              'blockName': 'Wing A',
              'occupied': true,
            },
            {
              'id': 'unit-3',
              'number': 'Shop-02',
              'displayName': null,
              'unitCategory': 'SHOP',
              'blockName': 'Shop',
              'occupied': false,
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final units = await repository.loadUnits('society & one');

      expect(units, hasLength(3));
      expect(units.first.label, 'A-101');
      expect(units[1].occupied, isTrue);
      expect(units.last.label, 'Shop-02');
    });

    test('submits the resident registration payload', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/register');
        expect(request.headers['Content-Type'], 'application/json');
        expect(
          jsonDecode(request.body),
          {
            'fullName': 'Taylor Resident',
            'email': 'taylor@example.com',
            'phone': '+91 9876543210',
            'password': 'password-123',
            'confirmPassword': 'password-123',
            'societyId': 'society-1',
            'unitId': 'unit-1',
            'type': 'OWNER',
            'intercom': '204',
          },
        );
        return http.Response(
          jsonEncode({'membershipId': 'membership-1', 'userId': 'user-1'}),
          201,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final result = await repository.registerResident(
        fullName: ' Taylor Resident ',
        email: ' Taylor@Example.com ',
        phone: '+91 9876543210',
        password: 'password-123',
        confirmPassword: 'password-123',
        societyId: 'society-1',
        unitId: 'unit-1',
        membershipType: 'OWNER',
        intercom: ' 204 ',
      );

      expect(result.membershipId, 'membership-1');
      expect(result.userId, 'user-1');
    });

    test('surfaces registration errors returned by the API', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'This unit is already occupied.'}),
          400,
        ),
      );
      addTearDown(client.close);
      final repository = _repository(client);

      await expectLater(
        repository.registerResident(
          fullName: 'Taylor Resident',
          email: 'taylor@example.com',
          phone: '+91 9876543210',
          password: 'password-123',
          confirmPassword: 'password-123',
          societyId: 'society-1',
          unitId: 'unit-1',
          membershipType: 'OWNER',
        ),
        throwsA(
          isA<ResidentRegistrationException>().having(
            (error) => error.message,
            'message',
            'This unit is already occupied.',
          ),
        ),
      );
    });
  });
}

ResidentRegistrationRepository _repository(http.Client client) =>
    ResidentRegistrationRepository(
      client: client,
      baseUrl: Uri.parse('https://api.example.com/api'),
    );
