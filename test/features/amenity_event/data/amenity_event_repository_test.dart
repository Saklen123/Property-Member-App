import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/amenity_event/data/amenity_event_repository.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('ResidentAmenityEventRepository', () {
    test('loads resident amenities and bookings with auth and unit scope',
        () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer resident-token');
        if (request.url.path == '/api/amenity/amenities') {
          expect(request.method, 'GET');
          return http.Response(jsonEncode([_amenityJson()]), 200);
        }
        if (request.url.path == '/api/amenity/bookings') {
          expect(request.method, 'GET');
          expect(request.url.queryParameters['unitId'], 'unit-1');
          return http.Response(jsonEncode([_bookingJson()]), 200);
        }
        fail('Unexpected request ${request.url}');
      });
      addTearDown(client.close);
      final repository = ResidentAmenityEventRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final amenities = await repository.loadAmenities();
      final bookings = await repository.loadMyBookings();

      expect(amenities.single.name, 'Swimming Pool');
      expect(amenities.single.rateLabel, '₹250.00/person/hr');
      expect(bookings.single.amenityName, 'Swimming Pool');
      expect(bookings.single.netChargeMinor, 25000);
    });

    test('creates a booking for the resident unit with UTC slot times',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/amenity/bookings');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['amenityId'], 'amenity-1');
        expect(body['unitId'], 'unit-1');
        expect(body['persons'], 2);
        expect(body['startsAt'], '2026-03-14T05:30:00.000Z');
        expect(body['endsAt'], '2026-03-14T06:30:00.000Z');
        return http.Response(jsonEncode(_bookingJson()), 201);
      });
      addTearDown(client.close);
      final repository = ResidentAmenityEventRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await repository.createBooking(
        amenityId: 'amenity-1',
        startsAt: DateTime.utc(2026, 3, 14, 5, 30),
        endsAt: DateTime.utc(2026, 3, 14, 6, 30),
        persons: 2,
      );
    });

    test('rejects non-resident sessions without making API requests', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = ResidentAmenityEventRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadAmenities(),
        throwsA(
          isA<ResidentAmenityEventException>().having(
            (error) => error.message,
            'message',
            'Amenity bookings and events are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('sends an RSVP for one guest without a client-supplied unit id',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/events/event-1/rsvp');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body, {'response': 'ACCEPTED', 'guests': 1});
        return http.Response(
          jsonEncode({
            'id': 'rsvp-1',
            'eventId': 'event-1',
            'response': 'ACCEPTED',
            'guests': 1,
            'respondedAt': '2026-03-01T10:00:00.000Z',
          }),
          201,
        );
      });
      addTearDown(client.close);
      final repository = ResidentAmenityEventRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final rsvp = await repository.respondToEvent(
        eventId: 'event-1',
        response: 'ACCEPTED',
        guests: 1,
      );

      expect(rsvp.response, 'ACCEPTED');
      expect(rsvp.guests, 1);
    });

    test('loads available slots and resident event RSVP details', () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/amenity/slots') {
          expect(request.url.queryParameters, {
            'amenityId': 'amenity-1',
            'date': '2026-03-14',
          });
          return http.Response(
            jsonEncode([
              {
                'startsAt': '2026-03-14T05:30:00.000Z',
                'endsAt': '2026-03-14T06:30:00.000Z',
                'booked': 1,
                'capacity': 8,
                'available': true,
                'elapsed': false,
              }
            ]),
            200,
          );
        }
        if (request.url.path == '/api/events') {
          expect(request.url.queryParameters['status'], 'PUBLISHED');
          return http.Response(jsonEncode([_eventJson()]), 200);
        }
        if (request.url.path == '/api/events/mine') {
          return http.Response(
            jsonEncode([
              {
                'event': _eventJson(),
                'myRsvp': {
                  'id': 'rsvp-1',
                  'eventId': 'event-1',
                  'response': 'ACCEPTED',
                  'guests': 1,
                  'respondedAt': '2026-03-01T10:00:00.000Z',
                },
              }
            ]),
            200,
          );
        }
        fail('Unexpected request ${request.url}');
      });
      addTearDown(client.close);
      final repository = ResidentAmenityEventRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final slots = await repository.loadSlots(
        amenityId: 'amenity-1',
        date: DateTime(2026, 3, 14),
      );
      final events = await repository.loadPublishedEvents();
      final invitations = await repository.loadMyEventInvitations();

      expect(slots.single.available, isTrue);
      expect(events.single.title, 'Community gathering');
      expect(invitations.single.myRsvp?.response, 'ACCEPTED');
    });
  });
}

Map<String, Object?> _amenityJson() => {
      'id': 'amenity-1',
      'name': 'Swimming Pool',
      'description': 'Pool facility',
      'paid': true,
      'ratePerPersonPerHourMinor': 25000,
      'bookingMode': 'SHARED',
      'capacity': 8,
      'slotMinutes': 60,
      'bookingDays': List.filled(7, true),
      'availableDays': List.filled(7, true),
      'openTime': '06:00',
      'closeTime': '22:00',
      'advanceBookingDays': 30,
      'active': true,
    };

Map<String, Object?> _bookingJson() => {
      'id': 'booking-1',
      'amenityId': 'amenity-1',
      'amenityName': 'Swimming Pool',
      'unitId': 'unit-1',
      'unitLabel': 'Wing A-101',
      'startsAt': '2026-03-14T05:30:00.000Z',
      'endsAt': '2026-03-14T06:30:00.000Z',
      'persons': 1,
      'kind': 'PRIOR',
      'status': 'CONFIRMED',
      'rateAtBookingMinor': 25000,
      'chargeMinor': 25000,
      'netChargeMinor': 25000,
      'notes': null,
    };

Map<String, Object?> _eventJson() => {
      'id': 'event-1',
      'title': 'Community gathering',
      'description': 'Meet your neighbours.',
      'amenityId': 'amenity-1',
      'amenityName': 'Clubhouse',
      'startsAt': '2026-03-20T10:00:00.000Z',
      'endsAt': '2026-03-20T11:00:00.000Z',
      'status': 'PUBLISHED',
      'billing': 'SOCIETY_HOSTED',
      'ticketPriceMinor': 0,
      'maxGuests': 100,
      'rsvpBy': '2026-03-18T18:00:00.000Z',
      'venueNote': 'Main hall',
      'guestCount': 10,
    };

AuthSession _session({String role = 'RESIDENT'}) => AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'profile-1',
        role: role,
        label: 'Resident',
        sublabel: 'Wing A-101',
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
