import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/auth/data/resident_profile_repository.dart';
import 'package:jinanam_property_member/features/pets/data/pet_repository.dart';
import 'package:jinanam_property_member/features/pets/presentation/pages/resident_pet_agreement_page.dart';

void main() {
  testWidgets('shows current unit members and richly formatted agreement',
      (tester) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/pet-agreement/status':
          return http.Response(
            jsonEncode({
              'enablePetOption': true,
              'hasPublishedAgreement': true,
              'acceptedCurrentVersion': true,
              'hasPreviouslyAcceptedOlderVersion': false,
              'agreementVersionId': 'version-1',
              'agreementVersion': '1.3',
              'agreementTitle': 'Pet Ownership Agreement',
              'agreementHtml':
                  '<h2>Pet care requirements</h2><p><strong>Keep pets</strong> safe.</p><ul><li>Use a leash.</li></ul>',
              'acceptedAt': '2026-12-01T10:00:00.000Z',
            }),
            200,
          );
        case '/api/auth/me':
          return http.Response(
            jsonEncode({
              'name': 'Ramesh Verma',
              'assignedUnits': [
                {
                  'unitId': 'unit-1',
                  'unitNumber': '0704',
                  'blockName': 'Block A',
                  'unitCategory': 'FLAT',
                  'societyName': 'Jinanam Residency',
                  'residentType': 'TENANT',
                },
              ],
            }),
            200,
          );
        case '/api/me/unit-details':
          return http.Response(
            jsonEncode({
              'unit': {
                'id': 'unit-1',
                'number': '0704',
                'blockName': 'Block A',
                'unitCategory': 'FLAT',
              },
              'members': [
                {'name': 'Ramesh Verma', 'type': 'TENANT'},
                {'name': 'Priya Verma', 'type': 'OWNER'},
              ],
              'pets': [],
            }),
            200,
          );
        default:
          return http.Response('Not found', 404);
      }
    });
    addTearDown(client.close);
    final store = _SessionStore(_residentSession());
    final baseUrl = Uri.parse('https://api.example.com/api');

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentPetAgreementPage(
          unitId: 'unit-1',
          unitLabel: 'Outdated unit label',
          repository: PetRepository(
            client: client,
            sessionStore: store,
            baseUrl: baseUrl,
          ),
          profileRepository: ResidentProfileRepository(
            client: client,
            sessionStore: store,
            baseUrl: baseUrl,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jinanam Residency'), findsOneWidget);
    expect(find.text('Stale session name'), findsNothing);
    expect(find.text('Outdated unit label'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text
                .toPlainText()
                .contains('Block / Unit: Block A · Unit 0704'),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text
                .toPlainText()
                .contains('Ramesh Verma (TENANT), Priya Verma (OWNER)'),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.data == 'Accepted: 01/12/2026, 03:30 PM',
      ),
      findsOneWidget,
    );
    final heading = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText() == 'Pet care requirements',
      ),
    );
    expect((heading.text as TextSpan).style?.fontWeight, FontWeight.w700);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('Use a leash.'),
      ),
      findsOneWidget,
    );
  });
}

AuthSession _residentSession() => const AuthSession(
      accessToken: 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'resident:unit-1',
        role: 'RESIDENT',
        label: 'Stale session name',
        sublabel: 'Stale unit label',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

class _SessionStore implements AuthSessionStore {
  const _SessionStore(this.session);

  final AuthSession session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
