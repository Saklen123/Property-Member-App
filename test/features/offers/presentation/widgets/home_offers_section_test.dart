import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/offers/data/resident_offers_repository.dart';
import 'package:jinanam_property_member/features/offers/presentation/widgets/home_offers_section.dart';

void main() {
  testWidgets('shows at most six active ads and advances the carousel', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/ads/resident/active');
      return http.Response(jsonEncode(_offersJson(8)), 200);
    });
    addTearDown(client.close);

    final repository = ResidentOffersRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeOffersSection(repository: repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AnimatedContainer), findsNWidgets(6));
    expect(
      tester.getSize(find.byKey(const ValueKey('offer-indicator-0'))).width,
      26,
    );

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byKey(const ValueKey('offer-indicator-1'))).width,
      26,
    );
  });
}

List<Map<String, Object?>> _offersJson(int count) => List.generate(
      count,
      (index) => {
        'id': 'banner-$index',
        'title': 'Offer $index',
        'imageUrl': 'https://images.example.test/banner-$index.jpg',
        'linkUrl': 'https://offers.example.test/$index',
        'expiresAt': null,
      },
    );

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'resident-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'resident:unit-1',
          role: 'RESIDENT',
          label: 'Resident',
          sublabel: 'A-101',
          unitId: 'unit-1',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> save(AuthSession session) async {}

  @override
  Future<void> clear() async {}
}
