import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/offers/data/resident_offers_repository.dart';

void main() {
  group('ResidentOffersRepository', () {
    test('loads active member banners from the resident endpoint', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/ads/resident/active');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(
          jsonEncode([
            {
              'id': 'offer-1',
              'title': 'Weekend dining offer',
              'imageUrl': 'https://cdn.example.com/offer.jpg',
              'linkUrl': 'https://offers.example.com/weekend',
              'expiresAt': '2026-12-10T00:00:00.000Z',
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final offers = await repository.loadActiveOffers();

      expect(offers.single.title, 'Weekend dining offer');
      expect(offers.single.imageUrl, 'https://cdn.example.com/offer.jpg');
      expect(offers.single.linkUrl, 'https://offers.example.com/weekend');
      expect(offers.single.expiresAt?.day, 10);
    });

    test('loads popup banners from the ordered resident popup endpoint',
        () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/ads/resident/popup');
        expect(request.headers['Authorization'], 'Bearer resident-token');
        return http.Response(
          jsonEncode([
            {
              'id': 'popup-1',
              'title': 'First popup',
              'imageUrl': 'https://cdn.example.com/first.jpg',
              'linkUrl': 'https://offers.example.com/first',
              'status': 'ACTIVE',
              'section': 'POPUP',
              'popupOrder': 1,
              'expiresAt': null,
            },
            {
              'id': 'popup-2',
              'title': 'Second popup',
              'imageUrl': 'https://cdn.example.com/second.jpg',
              'linkUrl': 'https://offers.example.com/second',
              'status': 'ACTIVE',
              'section': 'POPUP',
              'popupOrder': 2,
              'expiresAt': null,
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final repository = _repository(client);

      final banners = await repository.loadPopupBanners();

      expect(banners.map((banner) => banner.title), [
        'First popup',
        'Second popup',
      ]);
    });

    test('rejects non-resident sessions before making API requests', () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = ResidentOffersRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadActiveOffers(),
        throwsA(
          isA<ResidentOffersException>().having(
            (error) => error.message,
            'message',
            'Offers are available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });
  });
}

ResidentOffersRepository _repository(http.Client client) =>
    ResidentOffersRepository(
      client: client,
      sessionStore: _SessionStore(_session()),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );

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
