import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/unit_details/data/unit_details_repository.dart';

void main() {
  group('UnitDetailsRepository', () {
    test('loads scoped unit details and includes only approved members',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/me/unit-details');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(jsonEncode(_unitDetailsJson()), 200);
      });
      addTearDown(client.close);
      final repository = UnitDetailsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final result = await repository.loadMyUnitDetails();

      expect(result.unit.identifier, 'A-101');
      expect(result.unit.floor, 4);
      expect(result.unit.areaSqft, 980);
      expect(result.unitMembers, hasLength(1));
      expect(result.unitMembers.single.relationship, 'Owner');
      expect(result.familyMembers, hasLength(1));
      expect(result.slots, hasLength(1));
      expect(result.bikes, hasLength(1));
      expect(result.vehicleCount, 2);
      expect(result.staff.single.name, 'Ramesh Kumar');
      expect(result.documents.single.fileName, 'Sale deed.pdf');
      expect(result.pets.single.name, 'Milo');
    });

    test('downloads a unit document through the resident-authenticated API',
        () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/me/unit-details') {
          return http.Response(jsonEncode(_unitDetailsJson()), 200);
        }
        expect(
          request.url.path,
          '/api/admin-files/resident/download/document-1',
        );
        expect(request.url.queryParameters['inline'], 'false');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response.bytes(
          [37, 80, 68, 70],
          200,
          headers: {
            'content-type': 'application/pdf',
            'content-disposition': 'attachment; filename="Sale deed.pdf"',
          },
        );
      });
      addTearDown(client.close);
      final repository = UnitDetailsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );
      final details = (await repository.loadMyUnitDetails()).documents.single;

      final file = await repository.downloadDocument(details);

      expect(file.bytes, [37, 80, 68, 70]);
      expect(file.contentType, 'application/pdf');
      expect(file.fileName, 'Sale deed.pdf');
    });

    test('rejects non-resident sessions before making a request', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = UnitDetailsRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyUnitDetails(),
        throwsA(
          isA<UnitDetailsException>().having(
            (error) => error.message,
            'message',
            'Unit Details are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('reports incomplete unit details instead of displaying partial data',
        () async {
      final client = MockClient(
        (_) async => http.Response(
            jsonEncode({
              'unit': {'id': 'unit-1'}
            }),
            200),
      );
      addTearDown(client.close);
      final repository = UnitDetailsRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await expectLater(
        repository.loadMyUnitDetails(),
        throwsA(
          isA<UnitDetailsException>().having(
            (error) => error.message,
            'message',
            contains('Invalid "blockId"'),
          ),
        ),
      );
    });
  });
}

Map<String, Object?> _unitDetailsJson() => {
      'unit': {
        'id': 'unit-1',
        'blockId': 'block-1',
        'number': 'A-101',
        'displayName': null,
        'floor': 4,
        'areaSqft': 980,
        'unitType': '3 BHK',
        'unitCategory': 'FLAT',
        'blockName': 'Wing A',
      },
      'members': [
        _memberJson(
          membershipId: 'membership-1',
          type: 'OWNER',
          name: 'Ramesh Kumar',
          approval: 'APPROVED',
        ),
        _memberJson(
          membershipId: 'membership-2',
          type: 'OWNER_FAMILY',
          name: 'Meena Kumar',
          approval: 'APPROVED',
        ),
        _memberJson(
          membershipId: 'membership-3',
          type: 'TENANT',
          name: 'Old Tenant',
          approval: 'PENDING',
        ),
      ],
      'vehicles': {
        'slots': [
          {
            'id': 'slot-1',
            'floorId': 'floor-1',
            'floorLabel': 'Parking Floor 1',
            'slotNo': 'A-01',
            'comment': null,
            'assignment': {
              'id': 'assignment-1',
              'unitId': 'unit-1',
              'unitLabel': 'A-101',
              'membershipId': 'membership-1',
              'memberName': 'Ramesh Kumar',
              'residentName': 'Ramesh Kumar',
              'vehicleNo': 'MH01AB2546',
              'vehicleType': '4_WHEELER',
              'stickerNo': 'ST-01',
              'makeModel': 'Honda City',
              'color': 'White',
              'rfid': 'RFID-01',
              'fromDate': '2025-01-15T00:00:00.000Z',
              'toDate': null,
              'comment': null,
            },
          }
        ],
        'bikes': [
          {
            'id': 'bike-1',
            'floorId': 'floor-g',
            'floorLabel': 'Ground Floor',
            'unitId': 'unit-1',
            'unitLabel': 'A-101',
            'membershipId': 'membership-1',
            'memberName': 'Ramesh Kumar',
            'vehicleNo': 'MH02CD1234',
            'makeModel': 'Honda Activa',
            'color': 'Blue',
            'stickerNo': 'ST-02',
            'rfid': 'RFID-02',
            'comment': null,
          }
        ],
      },
      'staff': [
        {
          'id': 'staff-1',
          'code': 'ST-01',
          'name': 'Ramesh Kumar',
          'designation': 'Housekeeping',
          'department': 'Housekeeping',
          'phone': '9876543210',
          'startDate': '2024-06-01T00:00:00.000Z',
          'category': 'RESIDENT_STAFF',
          'status': 'ACTIVE',
          'unitNumber': '101',
          'unitBlockName': 'Wing A',
          'unitNumbers': ['A-101'],
          'shiftNames': ['Morning'],
        }
      ],
      'documents': [
        {
          'id': 'document-1',
          'fileName': 'Sale deed.pdf',
          'fileUrl': 'https://files.example.com/sale-deed.pdf',
          'description': 'Property document',
          'visibility': 'ALL_MEMBERS',
          'uploadedByName': 'Admin',
          'updatedByName': null,
          'deletedByName': null,
          'lastAction': 'uploaded',
          'lastActionAt': '2025-01-15T00:00:00.000Z',
          'createdAt': '2025-01-15T00:00:00.000Z',
          'updatedAt': '2025-01-15T00:00:00.000Z',
        }
      ],
      'pets': [
        {
          'id': 'pet-1',
          'unitId': 'unit-1',
          'name': 'Milo',
          'breed': 'Labrador',
          'species': 'Dog',
          'color': 'Golden',
          'gender': 'MALE',
          'dob': '2022-05-10',
          'vaccinated': true,
          'info': 'Friendly dog',
          'photoUrl': null,
          'photoPublicId': null,
          'vaccinationCertUrl': null,
          'vaccinationCertPublicId': null,
          'adoptionCertUrl': null,
          'adoptionCertPublicId': null,
          'neuterCertUrl': null,
          'neuterCertPublicId': null,
        }
      ],
    };

Map<String, Object?> _memberJson({
  required String membershipId,
  required String type,
  required String name,
  required String approval,
}) =>
    {
      'membershipId': membershipId,
      'userId': 'user-$membershipId',
      'name': name,
      'email': '${name.toLowerCase().replaceAll(' ', '.')}@example.com',
      'phone': '9876543210',
      'type': type,
      'approval': approval,
      'designation': null,
      'isCommittee': false,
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
