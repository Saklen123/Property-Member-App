import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';
import 'package:jinanam_property_member/features/society_admin/gatekeeper/data/society_admin_gatekeeper_repository.dart';

void main() {
  test('loads move-in and move-out records for Society Admin', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer society-admin-token');
      paths.add(request.url.path);
      if (request.url.path.endsWith('/move-in')) {
        expect(request.url.queryParameters['pendingOnly'], 'false');
        return http.Response(jsonEncode([_moveInJson]), 200);
      }
      if (request.url.path.endsWith('/move-out')) {
        return http.Response(jsonEncode([_moveOutJson]), 200);
      }
      return http.Response('', 404);
    });
    addTearDown(client.close);
    final repository = SocietyAdminGatekeeperRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadMoveInOut();

    expect(paths.toSet(), {
      '/api/gatekeeper/move-in',
      '/api/gatekeeper/move-out',
    });
    expect(data.moveIns.single.name, 'Anita Rao');
    expect(data.moveOuts.single.unitLabel, 'A · 101');
  });

  test('loads web workflow tabs and sends move-out actions to their routes',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final payload = switch (request.url.path) {
        '/api/gatekeeper/move-in/move-in-1' => {
            'request': _moveInJson,
            'documentsChecked': true,
            'checklistItems': [
              {'label': 'Identity proof', 'checked': true},
            ],
          },
        '/api/gatekeeper/move-in' => [_moveInJson],
        '/api/gatekeeper/move-out' => [_moveOutJson],
        '/api/gatekeeper/move-out/pending' => [
            {
              'slNo': 1,
              'unitId': 'unit-1',
              'unitLabel': 'A · 101',
              'initiatedDate': '2026-12-01T10:00:00.000Z',
            },
          ],
        '/api/gatekeeper/move-out/moved-out' => [
            {
              'slNo': 2,
              'unitId': 'unit-2',
              'unitLabel': 'B · 202',
              'movedOutDate': '2026-11-30T10:00:00.000Z',
            },
          ],
        '/api/gatekeeper/move-out/summary' => {
            'totalAmountDue': null,
            'totalExcessPaymentsAndIncentives': null,
            'net': null,
            'totalDefaulters': null,
            'paidIntimationsCount': 2,
          },
        _ => <String, Object?>{},
      };
      return http.Response(jsonEncode(payload), 200);
    });
    addTearDown(client.close);
    final repository = SocietyAdminGatekeeperRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _SessionStore(),
        baseUrl: Uri.parse('https://api.example.com/api'),
      ),
    );

    final data = await repository.loadMoveInOutDashboard();
    expect(data.activeMoveIns.single.name, 'Anita Rao');
    expect(data.moveInHistory.single.name, 'Anita Rao');
    expect(data.pendingMoveOuts.single.unitLabel, 'A · 101');
    expect(data.movedOuts.single.unitLabel, 'B · 202');
    expect(data.moveOutSummary.paidIntimationsCount, 2);
    final moveInDetail = await repository.loadMoveInDetail('move-in-1');
    expect(moveInDetail.documentsChecked, isTrue);
    expect(moveInDetail.checklistItems, ['Identity proof: Checked']);

    await repository.scheduleMoveIn(
      id: 'move-in-1',
      scheduledMoveInAt: '2026-12-02T10:00:00.000Z',
    );
    await repository.allowMoveOut('unit-1');
    await repository.setMoveOutHasDues(unitId: 'unit-1', hasDues: true);
    await repository.recordMoveOutPaymentIntimation('unit-1');
    await repository.deletePendingMoveOut('unit-1');

    final writes = requests.where((request) => request.method != 'GET');
    expect(
      writes.map((request) => '${request.method} ${request.url.path}'),
      containsAll([
        'POST /api/gatekeeper/move-in/move-in-1/schedule',
        'POST /api/gatekeeper/move-out/unit-1/allow',
        'PATCH /api/gatekeeper/move-out/unit-1/has-dues',
        'POST /api/gatekeeper/move-out/payment-intimations',
        'DELETE /api/gatekeeper/move-out/pending/unit-1',
      ]),
    );
    final schedule = writes.firstWhere(
      (request) => request.url.path.endsWith('/schedule'),
    );
    expect(
      jsonDecode(schedule.body),
      {'scheduledMoveInAt': '2026-12-02T10:00:00.000Z'},
    );
    final hasDues = writes.firstWhere(
      (request) => request.url.path.endsWith('/has-dues'),
    );
    expect(jsonDecode(hasDues.body), {'hasDues': true});
  });
}

const _moveInJson = {
  'id': 'move-in-1',
  'name': 'Anita Rao',
  'blockName': 'A',
  'unitNumber': '101',
  'moveInDate': '2026-12-01',
  'approved': true,
  'trackerStatus': 'APPROVED',
  'scheduledMoveInAt': null,
  'finalVerifiedAt': null,
};

const _moveOutJson = {
  'unitId': 'unit-1',
  'unitLabel': 'A · 101',
  'primaryContactName': 'Anita Rao',
  'billToPartyName': 'Anita Rao',
  'hasDues': false,
  'allowed': true,
  'allowedAt': '2026-12-01T10:00:00.000Z',
  'movedOutAt': null,
  'nocStatus': 'APPROVED',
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
