import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/helpdesk/data/helpdesk_repository.dart';

void main() {
  group('HelpdeskRepository', () {
    test('parses resident categories and tickets', () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer resident-token');
        if (request.url.path.endsWith('/helpdesk/categories')) {
          return http.Response(
            jsonEncode([
              {
                'id': 'maintenance',
                'name': 'Maintenance',
                'subCategories': ['Plumbing'],
              }
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([_ticketJson()]), 200);
      });
      addTearDown(client.close);
      final repository = HelpdeskRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final categories = await repository.loadCategories();
      final tickets = await repository.loadMyTickets();

      expect(categories.single.subCategories, ['Plumbing']);
      expect(tickets.single.ticketNumber, 'HD-1001');
      expect(tickets.single.status, HelpdeskStatus.open);
      expect(tickets.single.events.single.note, 'We are looking into it.');
      expect(tickets.single.events.single.actorRole, 'SOCIETY_ADMIN');
      expect(tickets.single.events.single.readBy.single.userName, 'A Resident');
    });

    test('creates a personal request with the resident unit', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response('{}', 201);
      });
      addTearDown(client.close);
      final repository = HelpdeskRepository(
        client: client,
        sessionStore: _SessionStore(_session(unitId: 'unit-42')),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await repository.createTicket(
        requestType: 'PERSONAL',
        categoryId: 'maintenance',
        description: 'Leaking tap',
        isUrgent: true,
        subCategory: 'Plumbing',
        attachmentUrls: const ['https://files.example.com/photo.jpg'],
      );

      expect(capturedRequest.method, 'POST');
      expect(capturedRequest.url.path, '/api/helpdesk/tickets');
      expect(jsonDecode(capturedRequest.body), {
        'requestType': 'PERSONAL',
        'categoryId': 'maintenance',
        'unitId': 'unit-42',
        'description': 'Leaking tap',
        'isUrgent': true,
        'subCategory': 'Plumbing',
        'attachmentUrls': ['https://files.example.com/photo.jpg'],
      });
    });

    test('rejects non-resident accounts before making an API request',
        () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = HelpdeskRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
      );

      await expectLater(
        repository.loadMyTickets(),
        throwsA(
          isA<HelpdeskException>().having(
            (error) => error.message,
            'message',
            'HelpDesk is available to resident accounts only.',
          ),
        ),
      );
      expect(requestCount, 0);
    });

    test('sends required notes for status changes and resident comments',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 200);
      });
      addTearDown(client.close);
      final repository = HelpdeskRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      await repository.updateStatus(
        id: 'ticket-1',
        status: 'CLOSED',
        note: 'Resolved.',
      );
      await repository.addComment(
        id: 'ticket-1',
        note: 'Thank you.',
        attachments: const [
          HelpdeskAttachment(
            url: 'https://files.example.com/photo.jpg',
            fileName: 'photo.jpg',
            mimeType: 'image/jpeg',
            fileSize: 12,
          ),
        ],
      );

      expect(requests[0].method, 'PATCH');
      expect(jsonDecode(requests[0].body), {
        'status': 'CLOSED',
        'note': 'Resolved.',
      });
      expect(requests[1].method, 'POST');
      expect(jsonDecode(requests[1].body), {
        'note': 'Thank you.',
        'audience': 'RESIDENT',
        'attachments': [
          {
            'url': 'https://files.example.com/photo.jpg',
            'fileName': 'photo.jpg',
            'mimeType': 'image/jpeg',
            'fileSize': 12,
          }
        ],
      });
    });

    test('supports Society Admin create, view, edit, and replies', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final payload = switch ((request.method, request.url.path)) {
          ('GET', '/api/helpdesk/categories') => [
              {
                'id': 'category-1',
                'name': 'Maintenance',
                'subCategories': ['Plumbing'],
              }
            ],
          ('GET', '/api/helpdesk/tickets') => [_adminTicketJson()],
          ('GET', '/api/helpdesk/tickets/ticket-1') => _adminTicketJson(),
          _ => <String, Object?>{'ok': true},
        };
        return http.Response(jsonEncode(payload), 200);
      });
      addTearDown(client.close);
      final repository = HelpdeskRepository(
        client: client,
        sessionStore: _SessionStore(_session(role: 'SOCIETY_ADMIN')),
        baseUrl: Uri.parse('https://api.example.com/api'),
      );

      final categories = await repository.loadAdminCategories();
      final tickets = await repository.loadAdminTickets('OPEN');
      final detail = await repository.loadAdminTicket('ticket-1');
      await repository.createAdminTicket(
        requestType: 'PERSONAL',
        categoryId: 'category-1',
        unitId: 'unit-42',
        description: 'Repair the leaking tap.',
        isUrgent: true,
        subCategory: 'Plumbing',
      );
      await repository.updateAdminTicketFields(
        id: 'ticket-1',
        categoryId: 'category-1',
        description: 'Updated request.',
        isUrgent: false,
        subCategory: null,
        preferredServiceDate: null,
        serviceTime: null,
      );
      await repository.updateAdminTicketStatus(
        id: 'ticket-1',
        status: 'IN_PROGRESS',
        note: 'Technician assigned.',
      );
      await repository.addAdminComment(
        id: 'ticket-1',
        note: 'We are on the way.',
        audience: 'RESIDENT',
      );
      await repository.markAdminMessagesRead('ticket-1');

      expect(categories.single.name, 'Maintenance');
      expect(tickets.single.raisedByName, 'A Resident');
      expect(detail.events.single.audience, 'ADMIN_INTERNAL');
      expect(requests, hasLength(8));
      expect(
        requests.every(
          (request) => request.headers['Authorization'] == 'Bearer admin-token',
        ),
        isTrue,
      );
      expect(requests[1].url.queryParameters['status'], 'OPEN');
      expect(
        jsonDecode(requests[3].body),
        {
          'requestType': 'PERSONAL',
          'categoryId': 'category-1',
          'unitId': 'unit-42',
          'description': 'Repair the leaking tap.',
          'isUrgent': true,
          'subCategory': 'Plumbing',
        },
      );
      expect(
        jsonDecode(requests[4].body),
        {
          'categoryId': 'category-1',
          'description': 'Updated request.',
          'isUrgent': false,
          'subCategory': null,
          'preferredServiceDate': null,
          'serviceTime': null,
        },
      );
      expect(jsonDecode(requests[5].body), {
        'status': 'IN_PROGRESS',
        'note': 'Technician assigned.',
      });
      expect(jsonDecode(requests[6].body), {
        'note': 'We are on the way.',
        'audience': 'RESIDENT',
      });
    });

    test('does not allow a resident to use Society Admin helpdesk endpoints',
        () async {
      var requestCount = 0;
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('[]', 200);
      });
      addTearDown(client.close);
      final repository = HelpdeskRepository(
        client: client,
        sessionStore: _SessionStore(_session()),
      );

      await expectLater(
        repository.loadAdminTickets('OPEN'),
        throwsA(
          isA<HelpdeskException>().having(
            (error) => error.message,
            'message',
            'Society Admin access is required for HelpDesk management.',
          ),
        ),
      );
      expect(requestCount, 0);
    });
  });
}

Map<String, Object?> _ticketJson() => {
      'id': 'ticket-1',
      'ticketNumber': 'HD-1001',
      'requestType': 'PERSONAL',
      'categoryId': 'maintenance',
      'categoryName': 'Maintenance',
      'unitId': 'unit-42',
      'unitNumber': 'A-101',
      'status': 'OPEN',
      'isUrgent': false,
      'createdAt': '2025-01-02T03:04:05.000Z',
      'closedAt': null,
      'raisedByName': 'A Resident',
      'raisedByRole': 'RESIDENT',
      'description': 'The tap is leaking.',
      'attachmentUrls': [],
      'feedbackRating': null,
      'events': [
        {
          'id': 'event-1',
          'eventType': 'COMMENT',
          'note': 'We are looking into it.',
          'byName': 'HelpDesk Team',
          'byRole': 'SOCIETY_ADMIN',
          'audience': 'ADMIN_INTERNAL',
          'readBy': [
            {
              'userId': 'resident-1',
              'userName': 'A Resident',
              'userRole': 'RESIDENT',
              'readAt': '2025-01-02T05:04:05.000Z',
            },
          ],
          'before': 'OPEN',
          'after': 'IN_PROGRESS',
          'createdAt': '2025-01-02T04:04:05.000Z',
          'attachments': [],
        }
      ],
    };

Map<String, Object?> _adminTicketJson() => {
      ..._ticketJson(),
      'servicedByName': 'Maintenance Team',
      'supervisedByName': null,
      'assetInvolved': 'Kitchen tap',
      'natureType': 'COMPLAINT',
    };

AuthSession _session({
  String role = 'RESIDENT',
  String? unitId = 'unit-42',
}) =>
    AuthSession(
      accessToken: role == 'SOCIETY_ADMIN' ? 'admin-token' : 'resident-token',
      refreshToken: 'refresh-token',
      profile: AuthProfile(
        key: 'profile-1',
        role: role,
        label: 'Resident',
        sublabel: 'Flat A-101',
        unitId: unitId,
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
