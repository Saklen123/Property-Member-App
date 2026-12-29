import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/move_in_out/data/resident_move_in_out_models.dart';
import 'package:jinanam_property_member/features/move_in_out/data/resident_move_in_out_repository.dart';

void main() {
  test('loads, filters, creates, and edits resident move applications',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/checklist')) {
        return http.Response(
          jsonEncode([
            {
              'id': 'check-1',
              'label': 'Upload identity proof',
              'category': 'OWNER_IN',
              'sortOrder': 1,
            }
          ]),
          200,
        );
      }
      if (request.url.path.endsWith('/unit-eligibility')) {
        return http.Response(
          jsonEncode({
            'eligible': true,
            'unitLabel': 'A-101',
          }),
          200,
        );
      }
      if (request.method == 'GET') {
        return http.Response(jsonEncode([_applicationJson()]), 200);
      }
      expect(jsonDecode(request.body)['acknowledgedChecklist'], [
        {'id': 'check-1', 'label': 'Upload identity proof'},
      ]);
      return http.Response(jsonEncode(_applicationJson()), 200);
    });
    addTearDown(client.close);
    final repository = ResidentMoveInOutRepository(
      client: client,
      sessionStore: _SessionStore(),
      baseUrl: Uri.parse('https://api.example.com/api'),
    );
    addTearDown(repository.close);

    final applications = await repository.loadApplications(
      search: 'Anita Rao',
      requestType: 'IN',
      ownerTenant: 'OWNER',
      fromDate: '2026-12-01',
    );
    expect(applications.single.applicantName, 'Anita Rao');
    expect(applications.single.canResidentEdit, isTrue);

    final checklist = await repository.loadChecklist(
      ownerTenant: 'OWNER',
      requestType: 'IN',
    );
    expect(checklist.single.label, 'Upload identity proof');
    final eligibility = await repository.loadEligibility(
      excludeApplicationId: 'move-1',
      applicationType: 'MOVE_IN',
    );
    expect(eligibility.eligible, isTrue);
    expect(eligibility.unitLabel, 'A-101');

    final payload = ResidentMoveApplicationPayload(
      applicationType: 'MOVE_IN',
      applicantName: 'Anita Rao',
      ownerOrTenant: 'OWNER',
      applicantMembershipType: 'OWNER',
      applicantMembershipId: 'membership-1',
      applicantEmail: 'anita@example.com',
      applicantPhone: '9876543210',
      moveInDate: '2026-12-01',
      moveTime: null,
      moverCompany: null,
      aadhaarNumber: null,
      panNumber: null,
      passportNumber: null,
      passportExpiry: null,
      adultOccupants: 2,
      childOccupants: 0,
      petCount: 0,
      hasSpecialNeeds: false,
      specialNeedsDetails: null,
      emergencyContactName: null,
      emergencyContactPhone: null,
      acknowledgedChecklist: checklist,
    );
    await repository.createApplication(payload);
    await repository.updateApplication('move-1', payload);

    expect(
      requests.map((request) => '${request.method} ${request.url.path}'),
      [
        'GET /api/me/move-in-out',
        'GET /api/me/move-in-out/checklist',
        'GET /api/me/move-in-out/unit-eligibility',
        'POST /api/me/move-in-out',
        'PATCH /api/me/move-in-out/move-1',
      ],
    );
    expect(requests.first.url.queryParameters, {
      'search': 'Anita Rao',
      'requestType': 'IN',
      'ownerTenant': 'OWNER',
      'fromDate': '2026-12-01',
    });
    final eligibilityRequest = requests.singleWhere(
        (request) => request.url.path.endsWith('/unit-eligibility'));
    expect(eligibilityRequest.url.queryParameters, {
      'applicationType': 'MOVE_IN',
      'excludeApplicationId': 'move-1',
    });
    expect(
      requests.every(
        (request) =>
            request.headers['Authorization'] == 'Bearer resident-token',
      ),
      isTrue,
    );
  });
}

Map<String, Object?> _applicationJson() => {
      'id': 'move-1',
      'unitId': 'unit-1',
      'unitLabel': 'A-101',
      'unitNumber': '101',
      'blockName': 'A',
      'requestType': 'IN',
      'applicationType': 'MOVE_IN',
      'ownerOrTenant': 'OWNER',
      'ownerTenant': 'OWNER',
      'applicantMembershipType': 'OWNER',
      'applicantMembershipId': 'membership-1',
      'applicantName': 'Anita Rao',
      'applicantEmail': 'anita@example.com',
      'applicantPhone': '9876543210',
      'moveInDate': '2026-12-01',
      'moveTime': null,
      'moverCompany': null,
      'aadhaarNumber': null,
      'panNumber': null,
      'passportNumber': null,
      'passportExpiry': null,
      'adultOccupants': 2,
      'childOccupants': 0,
      'petCount': 0,
      'hasSpecialNeeds': false,
      'specialNeedsDetails': null,
      'emergencyContactName': null,
      'emergencyContactPhone': null,
      'acknowledgedChecklist': [
        {'id': 'check-1', 'label': 'Upload identity proof'},
      ],
      'status': 'PENDING',
      'overallStatus': 'PENDING',
      'societyAdminStatus': 'PENDING',
      'canResidentEdit': true,
      'approvalHistory': [
        {
          'stage': 'SOCIETY_ADMIN',
          'label': 'Society Admin',
          'status': 'PENDING',
          'actedByName': null,
          'actedByDesignation': null,
          'actedAt': null,
          'comment': null,
        }
      ],
      'approvedStatusLabel': 'Pending',
      'rejectionReason': null,
      'createdAt': '2026-11-01T00:00:00.000Z',
      'updatedAt': '2026-11-01T00:00:00.000Z',
    };

class _SessionStore implements AuthSessionStore {
  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'resident-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'profile-1',
          role: 'RESIDENT',
          label: 'Resident',
          sublabel: 'Flat A-101',
          unitId: 'unit-1',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> clear() async {}

  @override
  Future<void> save(AuthSession session) async {}
}
