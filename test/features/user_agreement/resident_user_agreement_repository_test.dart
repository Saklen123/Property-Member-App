import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/core/utils/agreement_pdf.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/auth/data/resident_profile_repository.dart';
import 'package:jinanam_property_member/features/user_agreement/data/user_agreement_repository.dart';
import 'package:jinanam_property_member/features/user_agreement/presentation/pages/resident_user_agreement_page.dart';
import 'package:jinanam_property_member/routes/app_routes.dart';

void main() {
  test('parses web acceptance metadata', () {
    final status = ResidentUserAgreementStatus.fromJson({
      'accepted': true,
      'agreement': null,
      'acceptance': {
        'acceptedAt': '2026-12-01T10:00:00.000Z',
        'memberType': 'OWNER',
      },
    });

    expect(status.accepted, isTrue);
    expect(status.acceptance.acceptedAt, DateTime.utc(2026, 12, 1, 10));
    expect(status.acceptance.memberType, 'OWNER');
  });

  test('builds a PDF for long agreement documents', () async {
    final bytes = await buildAgreementPdf(
      pageTitle: 'User Agreement',
      agreementTitle: 'Resident Terms',
      version: 'v1',
      unitLabel: 'A-101',
      residentLabel: 'Resident',
      acceptedLabel: '01/12/2026 10:00',
      memberType: 'OWNER',
      content:
          List.filled(300, 'Residents must follow society rules.').join('\n\n'),
    );

    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    expect(bytes.length, greaterThan(1000));
  });

  test('loads published agreement status and accepts the agreement', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      expect(request.headers['authorization'], 'Bearer resident-token');
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'accepted': false,
            'agreement': {
              'id': 'agreement-1',
              'version': 'v1',
              'title': 'Resident Terms',
              'content':
                  '<p>Residents must follow <strong>society rules</strong>.</p>'
                      '<ul><li>Keep noise down.</li></ul>',
              'publishedAt': '2026-12-01T10:00:00.000Z',
            },
          }),
          200,
        );
      }
      if (request.method == 'POST') {
        expect(request.url.path,
            '/api/user-agreement/resident/accept/agreement-1');
        return http.Response(
          jsonEncode({
            'id': 'acceptance-1',
            'agreementId': 'agreement-1',
            'userId': 'resident-1',
          }),
          200,
        );
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);

    final repository = ResidentUserAgreementRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(repository.close);

    final status = await repository.loadStatus();
    await repository.accept(status.agreement!.id);

    expect(status.accepted, isFalse);
    expect(status.agreement!.title, 'Resident Terms');
    expect(
      status.agreement!.content,
      'Residents must follow society rules.\n\n• Keep noise down.',
    );
    expect(
      status.agreement!.htmlContent,
      '<p>Residents must follow <strong>society rules</strong>.</p>'
      '<ul><li>Keep noise down.</li></ul>',
    );
    expect(requests.map((request) => request.method), ['GET', 'POST']);
  });

  testWidgets('shows readable agreement text at first resident login',
      (tester) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      return http.Response(
        jsonEncode({
          'accepted': false,
          'agreement': {
            'id': 'agreement-1',
            'version': 'v1',
            'title': 'Resident Terms',
            'content':
                '<h2>Welcome</h2><p>Residents &amp; visitors must comply.</p>'
                    '<p>Keep shared areas clean.</p>',
            'publishedAt': '2026-12-01T10:00:00.000Z',
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final repository = ResidentUserAgreementRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentUserAgreementPage(
          isLoginGate: true,
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome', findRichText: true), findsOneWidget);
    expect(
      find.text('Residents & visitors must comply.', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('Keep shared areas clean.', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('<p>'), findsNothing);
    expect(find.text('I Agree'), findsOneWidget);
  });

  testWidgets('skips the accepted agreement page at resident login', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      return http.Response(
        jsonEncode({
          'accepted': true,
          'agreement': {
            'id': 'agreement-1',
            'version': 'v1',
            'title': 'Resident Terms',
            'content': '<p>Already accepted terms.</p>',
            'publishedAt': '2026-12-01T10:00:00.000Z',
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final repository = ResidentUserAgreementRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(repository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentUserAgreementPage(
          isLoginGate: true,
          repository: repository,
        ),
        routes: {
          AppRoutes.residentRulesGate: (_) =>
              const Scaffold(body: Text('Rules gate')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rules gate'), findsOneWidget);
    expect(find.text('User Agreement'), findsNothing);
    expect(find.text('Resident Terms'), findsNothing);
    expect(find.text('I Agree'), findsNothing);
  });

  testWidgets('shows current resident, unit, and rich agreement details',
      (tester) async {
    final client = MockClient((request) async {
      if (request.url.path ==
          '/api/user-agreement/resident/acceptance-status') {
        return http.Response(
          jsonEncode({
            'accepted': true,
            'agreement': {
              'id': 'agreement-1',
              'version': '1.3',
              'title': 'New agreement',
              'content': '<h2>Effective Date: 22 December 2026</h2>'
                  '<p><strong>Property:</strong> Haventria West County</p>'
                  '<ul><li>Follow the community guidelines.</li></ul>',
              'publishedAt': '2026-12-22T11:20:00.000Z',
            },
            'acceptance': {
              'acceptedAt': '2026-12-22T11:20:00.000Z',
              'memberType': 'TENANT',
            },
          }),
          200,
        );
      }
      if (request.url.path == '/api/auth/me') {
        return http.Response(
          jsonEncode({
            'name': 'Ramesh Verma',
            'profilePhotoUrl': null,
            'assignedUnits': [
              {
                'unitId': 'unit-1',
                'unitNumber': '0704',
                'blockName': 'Block A',
                'unitCategory': 'FLAT',
                'societyName': 'Haventria West County',
              },
            ],
          }),
          200,
        );
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final sessionStore = _SessionStore();
    final repository = ResidentUserAgreementRepository(
      client: client,
      sessionStore: sessionStore,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    final profileRepository = ResidentProfileRepository(
      client: client,
      sessionStore: sessionStore,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ResidentUserAgreementPage(
          repository: repository,
          profileRepository: profileRepository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Haventria West County'), findsOneWidget);
    _expectRichTextContains(tester, 'Block A · Unit 0704');
    _expectRichTextContains(tester, 'Ramesh Verma (TENANT)');
    _expectRichTextContains(tester, 'Version: 1.3');
    expect(
      find.text('Accepted: 22/12/2026, 04:50 PM'),
      findsOneWidget,
    );
    _expectRichTextContains(tester, 'Follow the community guidelines.');
    expect(find.text('•'), findsOneWidget);
    final propertyLine = tester
        .widgetList<RichText>(find.byType(RichText))
        .firstWhere(
            (widget) => widget.text.toPlainText().contains('Property:'));
    expect(_spanHasWeight(propertyLine.text, 'Property:', FontWeight.w700),
        isTrue);
  });
}

void _expectRichTextContains(WidgetTester tester, String text) {
  expect(
    tester
        .widgetList<RichText>(find.byType(RichText))
        .any((widget) => widget.text.toPlainText().contains(text)),
    isTrue,
    reason: 'Expected rendered rich text to contain "$text".',
  );
}

bool _spanHasWeight(
  InlineSpan span,
  String text,
  FontWeight weight, [
  FontWeight? inheritedWeight,
]) {
  if (span is! TextSpan) return false;
  final currentWeight = span.style?.fontWeight ?? inheritedWeight;
  if (span.text?.contains(text) == true && currentWeight == weight) {
    return true;
  }
  return span.children?.any(
        (child) => _spanHasWeight(child, text, weight, currentWeight),
      ) ??
      false;
}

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
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
