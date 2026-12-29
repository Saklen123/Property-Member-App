import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/ads/data/society_admin_ads_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/profile/data/society_admin_profile_repository.dart';
import 'package:jinanam_property_member/features/society_admin/presentation/pages/society_admin_home_page.dart';

void main() {
  testWidgets(
    'shows five bottom tabs and only Society Admin modules in More',
    (tester) async {
      final client = _profileClient();
      addTearDown(client.close);
      final profileRepository = _createProfileRepository(client);
      addTearDown(profileRepository.close);

      await tester.pumpWidget(
        MaterialApp(
          home: SocietyAdminHomePage(
            profileRepository: profileRepository,
            adsRepository: _createAdsRepository(client),
          ),
        ),
      );
      for (final label in [
        'Dashboard',
        'Helpdesk',
        'Units',
        'Finance',
        'More',
      ]) {
        expect(find.text(label), findsWidgets);
      }

      await tester.tap(find.text('More').last);
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsWidgets);
      expect(find.text('Tarun Admin'), findsOneWidget);
      expect(find.text('Maple Residency'), findsOneWidget);
      expect(find.text('SOCIETY ADMIN account'), findsOneWidget);
      expect(find.text('Change photo'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('Delete Account'), findsNothing);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Switch Project'), findsOneWidget);
      expect(find.text(' '), findsNothing);
      expect(find.text('Add · View · Edit'), findsNothing);
      expect(find.text('View · Edit'), findsNothing);
      expect(find.text('View only'), findsNothing);
      expect(find.text('Role access'), findsNothing);

      for (final module in [
        'Gatekeeper',
        'Staff Manager',
        'Amenity & Event',
        'Construction Update',
        'Units & Users',
        'Parking',
        'Manage Pets',
        'Asset & Inventory',
        'Admin Files',
        'Vendor Master',
        'Rules & Violations',
        'Community Forms',
        'Ads',
        'Announcement',
        'Income',
        'Expense',
        'Bank & Cash',
        'Accounts',
        'Admin Reports',
        'Helpdesk',
        'Profile',
      ]) {
        final moduleFinder = find.text(module);
        expect(moduleFinder, findsWidgets, reason: '$module is missing');
        await tester.ensureVisible(moduleFinder.last);
        await tester.pumpAndSettle();
      }

      expect(find.text('Move In/Out'), findsNothing);
      expect(find.text('Announcements'), findsNothing);
      expect(find.text('Admin Reports'), findsWidgets);
    },
  );

  testWidgets(
    'opens Move In/Out inside Gatekeeper for move-in/out-only admins',
    (tester) async {
      final client = _profileClient();
      addTearDown(client.close);
      final profileRepository = _createProfileRepository(client);
      addTearDown(profileRepository.close);

      await tester.pumpWidget(
        MaterialApp(
          home: SocietyAdminHomePage(
            isAdminAccess: true,
            assignedModules: const {'move-in-out'},
            profileRepository: profileRepository,
            adsRepository: _createAdsRepository(client),
          ),
        ),
      );

      expect(find.text('Gatekeeper'), findsWidgets);
      expect(find.text('Move In/Out'), findsNothing);
      await tester.tap(find.text('Gatekeeper').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Move In/Out'), findsOneWidget);
      expect(find.text('Visitors'), findsNothing);
      expect(find.text('New Move-Out'), findsOneWidget);
      expect(find.bySemanticsLabel('Initiate Move Out'), findsOneWidget);
    },
  );

  testWidgets('limits Admin App Access modules and denies restricted tabs',
      (tester) async {
    final client = _profileClient();
    addTearDown(client.close);
    final profileRepository = _createProfileRepository(client);
    addTearDown(profileRepository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHomePage(
          isAdminAccess: true,
          assignedModules: const {'helpdesk'},
          profileRepository: profileRepository,
          adsRepository: _createAdsRepository(client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Helpdesk'), findsWidgets);
    expect(find.text('Units & Users'), findsNothing);
    expect(find.text('Gatekeeper'), findsNothing);

    await tester.tap(find.text('Finance').last);
    await tester.pumpAndSettle();

    expect(find.text('Access Denied'), findsWidgets);
    expect(
      find.text('Your account does not have permission to access Finance.'),
      findsOneWidget,
    );
  });

  testWidgets('uses a compact Units label in bottom navigation', (
    tester,
  ) async {
    final client = _profileClient();
    addTearDown(client.close);
    final profileRepository = _createProfileRepository(client);
    addTearDown(profileRepository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHomePage(
          profileRepository: profileRepository,
          adsRepository: _createAdsRepository(client),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Units'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Units & Users'),
      ),
      findsNothing,
    );
  });

  testWidgets('shows admin dashboard actions and opens the finance centre', (
    tester,
  ) async {
    final client = _profileClient();
    addTearDown(client.close);
    final profileRepository = _createProfileRepository(client);
    addTearDown(profileRepository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHomePage(
          profileRepository: profileRepository,
          adsRepository: _createAdsRepository(client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin society notice'), findsOneWidget);
    expect(find.text('Expired society notice'), findsNothing);
    expect(find.text('Draft society notice'), findsNothing);
    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.text('Gatekeeper'), findsOneWidget);
    expect(find.text('Units & Users'), findsOneWidget);

    final dashboardList = find.byType(ListView).first;
    await tester.dragUntilVisible(
      find.text('Manage your community'),
      dashboardList,
      const Offset(0, -350),
    );
    expect(find.text('Manage your community'), findsOneWidget);

    final financeAction = find.byKey(
      const ValueKey('admin-dashboard-finance'),
    );
    await tester.dragUntilVisible(
      financeAction,
      dashboardList,
      const Offset(0, -350),
    );
    await tester.tap(financeAction);
    await tester.pumpAndSettle();

    expect(find.text('Finance'), findsWidgets);
    expect(find.text('Income'), findsWidgets);
  });

  testWidgets('shows the signed-in admin name and profile actions', (
    tester,
  ) async {
    final client = _profileClient();
    addTearDown(client.close);
    final profileRepository = _createProfileRepository(client);
    addTearDown(profileRepository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHomePage(
          profileRepository: profileRepository,
          adsRepository: _createAdsRepository(client),
        ),
      ),
    );
    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();

    expect(find.text('Tarun Admin'), findsOneWidget);
    expect(find.text('Maple Residency'), findsOneWidget);
    expect(find.text('Change photo'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Delete Account'), findsNothing);

    await tester.tap(find.text('Change Password'));
    await tester.pumpAndSettle();
    expect(find.text('Current password'), findsOneWidget);
  });

  testWidgets('does not show a drawer menu button', (tester) async {
    final client = _profileClient();
    addTearDown(client.close);
    final profileRepository = _createProfileRepository(client);
    addTearDown(profileRepository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHomePage(
          profileRepository: profileRepository,
          adsRepository: _createAdsRepository(client),
        ),
      ),
    );

    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byType(Drawer), findsNothing);

    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    expect(find.text('Admin Reports'), findsWidgets);
    await tester.ensureVisible(find.text('Admin Reports').last);
    await tester.pumpAndSettle();

    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Gatekeeper'), findsOneWidget);
    expect(find.text('Admin Reports'), findsWidgets);
  });

  testWidgets('Admin Reports links to existing read-only report modules', (
    tester,
  ) async {
    final client = _profileClient();
    addTearDown(client.close);
    final profileRepository = _createProfileRepository(client);
    addTearDown(profileRepository.close);

    await tester.pumpWidget(
      MaterialApp(
        home: SocietyAdminHomePage(
          profileRepository: profileRepository,
          adsRepository: _createAdsRepository(client),
        ),
      ),
    );

    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    expect(find.text('Admin Reports'), findsWidgets);
    await tester.ensureVisible(find.text('Admin Reports').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin Reports').last);
    await tester.pumpAndSettle();

    expect(find.text('Financial reports'), findsOneWidget);
    expect(find.text('Accounts & ledgers'), findsOneWidget);
    expect(find.text('Operations & community'), findsOneWidget);
  });
}

MockClient _profileClient() => MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/api/auth/me') {
        return http.Response(
          jsonEncode({
            'id': 'user-1',
            'name': 'Tarun Admin',
            'email': 'admin@example.com',
            'phone': '1234567890',
            'role': 'SOCIETY_ADMIN',
          }),
          200,
        );
      }
      if (request.method == 'GET' &&
          request.url.path == '/api/ads' &&
          request.url.queryParameters['section'] == 'ADMIN') {
        return http.Response(
          jsonEncode([
            {
              'id': 'admin-banner-1',
              'title': 'Admin society notice',
              'imageUrl': 'https://files.example.test/admin-banner.png',
              'linkUrl': 'https://example.test/notice',
              'expiresAt': null,
              'status': 'ACTIVE',
              'section': 'ADMIN',
              'showInPopup': false,
              'popupOrder': 0,
              'createdByName': 'Admin',
              'createdAt': '2026-12-01T10:00:00.000Z',
            },
            {
              'id': 'expired-banner',
              'title': 'Expired society notice',
              'imageUrl': 'https://files.example.test/expired-banner.png',
              'linkUrl': 'https://example.test/expired',
              'expiresAt': '2020-01-01T00:00:00.000Z',
              'status': 'ACTIVE',
              'section': 'ADMIN',
              'showInPopup': false,
              'popupOrder': 0,
              'createdByName': 'Admin',
              'createdAt': '2020-01-01T10:00:00.000Z',
            },
            {
              'id': 'draft-banner',
              'title': 'Draft society notice',
              'imageUrl': 'https://files.example.test/draft-banner.png',
              'linkUrl': 'https://example.test/draft',
              'expiresAt': null,
              'status': 'DRAFT',
              'section': 'ADMIN',
              'showInPopup': false,
              'popupOrder': 0,
              'createdByName': 'Admin',
              'createdAt': '2026-12-01T10:00:00.000Z',
            },
          ]),
          200,
        );
      }
      return http.Response('', 404);
    });

SocietyAdminProfileRepository _createProfileRepository(http.Client client) {
  final sessionStore = _SessionStore();
  return SocietyAdminProfileRepository(
    sessionStore: sessionStore,
    api: SocietyAdminApi(
      client: client,
      sessionStore: sessionStore,
      baseUrl: Uri.parse('https://api.example.test/api'),
    ),
    uploadClient: client,
  );
}

SocietyAdminAdsRepository _createAdsRepository(http.Client client) =>
    SocietyAdminAdsRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'society-admin-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'admin-profile',
          role: 'SOCIETY_ADMIN',
          label: 'Maple Residency',
          sublabel: 'Society',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
