import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/amenity_event/data/society_admin_amenity_event_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  test('loads amenity setup and event rows for Society Admin', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      paths.add(request.url.path);
      if (request.url.path.endsWith('/amenity/amenities')) {
        return http.Response(jsonEncode([_amenityJson]), 200);
      }
      if (request.url.path.endsWith('/events')) {
        return http.Response(jsonEncode([_eventJson]), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminAmenityEventRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadData();

    expect(paths.toSet(), {'/api/amenity/amenities', '/api/events'});
    expect(data.amenities.single.name, 'Clubhouse');
    expect(data.events.single.title, 'Annual Gathering');
    expect(data.events.single.acceptedCount, 42);
  });
}

const _amenityJson = {
  'id': 'amenity-1',
  'name': 'Clubhouse',
  'description': 'Community hall',
  'chartAccountId': 'account-1',
  'paid': false,
  'ratePerPersonPerHourMinor': 0,
  'bookingMode': 'EXCLUSIVE',
  'capacity': 1,
  'slotMinutes': 60,
  'bookingDays': [true, true, true, true, true, true, true],
  'availableDays': [true, true, true, true, true, true, true],
  'openTime': '08:00',
  'closeTime': '22:00',
  'advanceBookingDays': 30,
  'active': true,
};

const _eventJson = {
  'id': 'event-1',
  'title': 'Annual Gathering',
  'description': 'Community celebration',
  'amenityId': 'amenity-1',
  'amenityName': 'Clubhouse',
  'bookingId': 'booking-1',
  'startsAt': '2026-12-20T10:00:00.000Z',
  'endsAt': '2026-12-20T13:00:00.000Z',
  'status': 'PUBLISHED',
  'billing': 'SOCIETY_HOSTED',
  'hostUnitId': null,
  'hostUnitLabel': null,
  'ticketPriceMinor': 0,
  'audience': 'EVERYONE',
  'maxGuests': null,
  'rsvpBy': null,
  'venueNote': null,
  'invitedCount': 80,
  'acceptedCount': 42,
  'declinedCount': 2,
  'guestCount': 55,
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
