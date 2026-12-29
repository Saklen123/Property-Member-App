import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/opinion_poll/data/resident_opinion_poll_repository.dart';
import 'package:jinanam_property_member/features/opinion_poll/data/society_admin_opinion_poll_repository.dart';
import 'package:jinanam_property_member/features/society_admin/data/society_admin_api.dart';

void main() {
  const residentSession = AuthSession(
    accessToken: 'resident-token',
    refreshToken: 'resident-refresh',
    profile: AuthProfile(
      key: 'resident-1',
      role: 'RESIDENT',
      label: 'Resident',
      sublabel: 'A-101',
      societyId: 'society-1',
      unitId: 'unit-1',
    ),
    requiresPasswordChange: false,
  );

  const adminSession = AuthSession(
    accessToken: 'admin-token',
    refreshToken: 'admin-refresh',
    profile: AuthProfile(
      key: 'admin-1',
      role: 'SOCIETY_ADMIN',
      label: 'Admin',
      sublabel: 'Society',
      societyId: 'society-1',
    ),
    requiresPasswordChange: false,
  );

  test('resident poll list and vote use the active unit and auth headers',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.method == 'GET') {
        return http.Response(jsonEncode([_residentPoll]), 200);
      }
      return http.Response('{"success":true}', 200);
    });
    final repository = ResidentOpinionPollRepository(
      sessionStore: _MemorySessionStore(residentSession),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    final polls = await repository.loadPolls(filter: 'active');
    await repository.vote('poll-1', ['option-1']);

    expect(polls.single.title, 'Community upgrade');
    expect(requests[0].url.path, '/api/opinion-polls/resident');
    expect(requests[0].url.queryParameters, {
      'filter': 'active',
      'unitId': 'unit-1',
    });
    expect(requests[0].headers['authorization'], 'Bearer resident-token');
    expect(requests[0].headers['x-society-id'], 'society-1');
    expect(requests[0].headers['x-unit-id'], 'unit-1');
    expect(requests[1].method, 'POST');
    expect(requests[1].url.path, '/api/opinion-polls/resident/poll-1/vote');
    expect(jsonDecode(requests[1].body), {
      'optionIds': ['option-1'],
      'unitId': 'unit-1',
    });
  });

  test('resident-only repository rejects an admin session before requesting',
      () async {
    var requested = false;
    final client = MockClient((_) async {
      requested = true;
      return http.Response('[]', 200);
    });
    final repository = ResidentOpinionPollRepository(
      sessionStore: _MemorySessionStore(adminSession),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    await expectLater(
      repository.loadPolls(),
      throwsA(isA<ResidentOpinionPollException>()),
    );
    expect(requested, isFalse);
  });

  test('admin repository exposes CRUD status and filtered response routes',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/responses')) {
        return http.Response(jsonEncode(_responseReport), 200);
      }
      if (request.method == 'GET') {
        return http.Response(jsonEncode([_adminPoll]), 200);
      }
      return http.Response('{"success":true}', 200);
    });
    final api = SocietyAdminApi(
      client: client,
      sessionStore: _MemorySessionStore(adminSession),
      baseUrl: Uri.parse('https://api.example.test/api'),
    );
    final repository = SocietyAdminOpinionPollRepository(api: api);
    addTearDown(() {
      repository.close();
      client.close();
    });

    expect((await repository.loadPolls()).single.title, 'Community upgrade');
    await repository.createPoll({'title': 'New poll'});
    await repository.updateStatus('poll-1', status: 'CLOSED');
    await repository.deletePoll('poll-1');
    final report = await repository.loadResponses(
      'poll-1',
      page: 2,
      limit: 10,
      search: 'A-101',
      fromDate: '2026-01-01',
      toDate: '2026-01-31',
    );

    expect(requests[1].method, 'POST');
    expect(requests[1].url.path, '/api/opinion-polls');
    expect(requests[2].method, 'PATCH');
    expect(requests[2].url.path, '/api/opinion-polls/poll-1/status');
    expect(jsonDecode(requests[2].body), {'status': 'CLOSED'});
    expect(requests[3].method, 'DELETE');
    expect(requests[3].url.path, '/api/opinion-polls/poll-1');
    expect(requests[4].url.path, '/api/opinion-polls/poll-1/responses');
    expect(requests[4].url.queryParameters, {
      'page': '2',
      'limit': '10',
      'search': 'A-101',
      'fromDate': '2026-01-01',
      'toDate': '2026-01-31',
    });
    expect(report.totalRespondents, 1);
    expect(report.rows.single.response, ['Yes']);
  });

  test('admin PDF export preserves active response filters', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response.bytes(
        [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31],
        200,
        headers: {'content-type': 'application/pdf'},
      );
    });
    final repository = SocietyAdminOpinionPollRepository(
      api: SocietyAdminApi(
        client: client,
        sessionStore: _MemorySessionStore(adminSession),
        baseUrl: Uri.parse('https://api.example.test/api'),
      ),
    );
    addTearDown(() {
      repository.close();
      client.close();
    });

    final file = await repository.downloadResponsesPdf(
      'poll-1',
      search: 'A-101',
      fromDate: '2026-01-01',
      toDate: '2026-01-31',
    );

    expect(captured.method, 'GET');
    expect(captured.url.path, '/api/opinion-polls/poll-1/responses/pdf');
    expect(captured.url.queryParameters, {
      'search': 'A-101',
      'fromDate': '2026-01-01',
      'toDate': '2026-01-31',
    });
    expect(captured.headers['accept'], 'application/pdf');
    expect(file.contentType, 'application/pdf');
    expect(String.fromCharCodes(file.bytes.take(4)), '%PDF');
  });
}

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

  final AuthSession session;

  @override
  Future<void> clear() async {}

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> save(AuthSession value) async {}
}

const _residentPoll = {
  'id': 'poll-1',
  'title': 'Community upgrade',
  'description': 'Choose a proposal.',
  'allowMultiple': false,
  'expiresAt': '2027-01-01T00:00:00.000Z',
  'status': 'ACTIVE',
  'effectiveStatus': 'ACTIVE',
  'createdAt': '2026-12-01T00:00:00.000Z',
  'options': [
    {
      'id': 'option-1',
      'label': 'Yes',
      'sortOrder': 0,
      'voteCount': 2,
      'percentage': 100,
    },
  ],
  'totalVoters': 2,
  'myResponse': null,
};

const _adminPoll = {
  'id': 'poll-1',
  'title': 'Community upgrade',
  'description': 'Choose a proposal.',
  'audience': 'ALL_OWNERS',
  'publishAt': null,
  'allowMultiple': false,
  'expiresAt': '2027-01-01T00:00:00.000Z',
  'status': 'ACTIVE',
  'effectiveStatus': 'ACTIVE',
  'createdByName': 'Admin',
  'createdByDesignation': null,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'options': [
    {
      'id': 'option-1',
      'label': 'Yes',
      'sortOrder': 0,
      'voteCount': 1,
      'percentage': 100,
    },
  ],
  'totalRespondents': 1,
};

const _responseReport = {
  'poll': {'title': 'Community upgrade'},
  'summary': {
    'totalRespondents': 1,
    'totalEligibleResidents': 2,
    'responseRate': 50,
  },
  'rows': [
    {
      'srNo': 1,
      'residentName': 'Resident One',
      'unit': 'A-101',
      'response': ['Yes'],
      'responseDateTime': '2026-12-01T00:00:00.000Z',
    },
  ],
  'pagination': {'page': 2, 'limit': 10, 'total': 11, 'totalPages': 2},
};
