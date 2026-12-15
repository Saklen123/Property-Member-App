import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/offers/data/resident_offers_repository.dart';
import 'package:jinanam_property_member/features/offers/presentation/widgets/resident_popup_ads.dart';

void main() {
  testWidgets('shows one popup per app opening and rotates to another ad',
      (tester) async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/ads/resident/popup');
      return http.Response(
        jsonEncode([
          _banner('popup-1', 'First popup'),
          _banner('popup-2', 'Second popup'),
        ]),
        200,
      );
    });
    addTearDown(client.close);
    final repository = ResidentOffersRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    final adStore = _AdStore();

    Widget buildApp(int launch) => MaterialApp(
          home: Scaffold(
            body: ResidentPopupAds(
              key: ValueKey(launch),
              repository: repository,
              adStore: adStore,
            ),
          ),
        );

    await tester.pumpWidget(buildApp(1));
    await tester.pumpAndSettle();

    expect(find.text('First popup'), findsOneWidget);
    expect(find.text('Second popup'), findsNothing);
    expect(find.text('Next'), findsNothing);
    expect(adStore.lastShownId, 'popup-1');

    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(buildApp(2));
    await tester.pumpAndSettle();

    expect(find.text('First popup'), findsNothing);
    expect(find.text('Second popup'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(adStore.lastShownId, 'popup-2');

    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
  });
}

class _AdStore implements ResidentPopupAdStore {
  String? lastShownId;

  @override
  Future<String?> readLastShownAdId() async => lastShownId;

  @override
  Future<void> saveLastShownAdId(String id) async {
    lastShownId = id;
  }
}

Map<String, Object?> _banner(String id, String title) => {
      'id': id,
      'title': title,
      'imageUrl': 'https://images.example.test/$id.jpg',
      'linkUrl': 'https://offers.example.test/$id',
      'status': 'ACTIVE',
      'section': 'POPUP',
      'popupOrder': id.endsWith('1') ? 1 : 2,
      'expiresAt': null,
    };

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'resident-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'resident-profile',
          role: 'RESIDENT',
          label: 'Resident',
          sublabel: 'A-101',
          unitId: 'unit-1',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
