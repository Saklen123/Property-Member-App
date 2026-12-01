import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/parking/data/parking_models.dart';
import 'package:jinanam_property_member/features/parking/data/parking_repository.dart';

void main() {
  group('ResidentParkingRepository', () {
    test('loads resident slots and bikes and formats vehicle details',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/me/parking');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(
          jsonEncode({
            'slots': [_slotJson()],
            'bikes': [_bikeJson()],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = ResidentParkingRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final parking = await repository.loadMyParking();
      final car = ResidentParkingItem.fromSlot(parking.slots.single);
      final bike = ResidentParkingItem.fromBike(parking.bikes.single);

      expect(car.slotLabel, 'P1 · Slot A-01');
      expect(car.registrationNumber, 'MH 01 AB 2546');
      expect(car.vehicleType, ParkingVehicleType.fourWheeler);
      expect(car.ownerName, 'Ramesh Kumar');
      expect(car.isAssigned, isTrue);
      expect(bike.slotLabel, 'G');
      expect(bike.vehicleType, ParkingVehicleType.twoWheeler);
      expect(bike.registrationNumber, 'MH 02 CD 1234');
      expect(bike.ownerName, 'Ramesh Kumar');
    });

    test('rejects non-resident sessions before making a request', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = ResidentParkingRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyParking(),
        throwsA(
          isA<ResidentParkingException>().having(
            (error) => error.message,
            'message',
            'Parking details are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('rejects malformed resident parking payloads', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'slots': []}), 200),
      );
      addTearDown(client.close);
      final repository = ResidentParkingRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await expectLater(
        repository.loadMyParking(),
        throwsA(
          isA<ResidentParkingException>().having(
            (error) => error.message,
            'message',
            contains('Invalid "bikes"'),
          ),
        ),
      );
    });
  });
}

Map<String, Object?> _slotJson() => {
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
        'vehicleNo': 'mh01ab2546',
        'vehicleType': '4_WHEELER',
        'stickerNo': 'ST-01',
        'makeModel': 'Honda City',
        'color': 'White',
        'rfid': 'RFID-01',
        'fromDate': '2025-01-15T00:00:00.000Z',
        'toDate': null,
        'comment': null,
      },
    };

Map<String, Object?> _bikeJson() => {
      'id': 'bike-1',
      'floorId': 'floor-ground',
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
