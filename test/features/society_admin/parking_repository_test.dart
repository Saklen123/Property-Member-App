import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/parking/data/society_admin_parking_repository.dart';

void main() {
  test('loads floors, slots, and bikes from read-only parking endpoints',
      () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      paths.add(request.url.path);
      if (request.url.path.endsWith('/parking/floors')) {
        return http.Response(jsonEncode([_floorJson]), 200);
      }
      if (request.url.path.endsWith('/parking/slots/all')) {
        return http.Response(jsonEncode([_slotJson]), 200);
      }
      if (request.url.path.endsWith('/parking/bikes/all')) {
        return http.Response(jsonEncode([_bikeJson]), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminParkingRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadParking();

    expect(paths.toSet(), {
      '/api/parking/floors',
      '/api/parking/slots/all',
      '/api/parking/bikes/all',
    });
    expect(data.floors.single.label, 'Parking Floor 1');
    expect(data.slots.single.assignment?.vehicleNo, 'KA01AB1234');
    expect(data.bikes.single.unitLabel, '102');
  });
}

const _floorJson = {
  'id': 'floor-1',
  'code': 'P1',
  'label': 'Parking Floor 1',
  'sortOrder': 1,
  'slotCount': 1,
};

const _slotJson = {
  'id': 'slot-1',
  'floorId': 'floor-1',
  'floorLabel': 'Parking Floor 1',
  'slotNo': '12',
  'comment': null,
  'assignment': {
    'id': 'assignment-1',
    'unitId': 'unit-1',
    'unitLabel': '101',
    'membershipId': 'membership-1',
    'memberName': 'Anita Rao',
    'residentName': 'Anita Rao',
    'vehicleNo': 'KA01AB1234',
    'vehicleType': '4_WHEELER',
    'stickerNo': 'ST-1',
    'makeModel': 'Sedan',
    'color': 'White',
    'rfid': 'RFID-1',
    'fromDate': null,
    'toDate': null,
    'comment': null,
  },
};

const _bikeJson = {
  'id': 'bike-1',
  'floorId': 'floor-1',
  'floorLabel': 'Parking Floor 1',
  'unitId': 'unit-2',
  'unitLabel': '102',
  'membershipId': 'membership-2',
  'memberName': 'Kiran Das',
  'vehicleNo': 'KA01CD5678',
  'makeModel': 'Scooter',
  'color': 'Blue',
  'stickerNo': 'ST-2',
  'rfid': 'RFID-2',
  'comment': null,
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
