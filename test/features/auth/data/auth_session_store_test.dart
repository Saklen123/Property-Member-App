import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';

void main() {
  group('AuthSessionRefresher', () {
    test('does not refresh an access token that is not near expiry', () async {
      var requests = 0;
      final session = _session(_tokenExpiringAt(_now.add(const Duration(
        minutes: 10,
      ))));
      final refresher = AuthSessionRefresher(
        sessionStore: _MemorySessionStore(session),
        client: MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }),
        baseUrl: Uri.parse('https://api.example.test/api'),
        clock: () => _now,
      );

      final result = await refresher.refreshIfNeeded(session);

      expect(result, session);
      expect(requests, 0);
    });

    test('rotates and persists tokens before the access token expires',
        () async {
      late http.Request request;
      final oldSession =
          _session(_tokenExpiringAt(_now.add(const Duration(seconds: 30))));
      final store = _MemorySessionStore(oldSession);
      final client = MockClient((value) async {
        request = value;
        return http.Response(
          jsonEncode(_sessionJson(
            accessToken: 'new-access-token',
            refreshToken: 'new-refresh-token',
          )),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final refresher = AuthSessionRefresher(
        sessionStore: store,
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
        clock: () => _now,
      );

      final refreshed = await refresher.refreshIfNeeded(oldSession);

      expect(request.method, 'POST');
      expect(request.url.path, '/api/auth/refresh');
      expect(jsonDecode(request.body), {'refreshToken': 'old-refresh-token'});
      expect(refreshed.accessToken, 'new-access-token');
      expect(refreshed.refreshToken, 'new-refresh-token');
      expect(store.savedSession, refreshed);
    });

    test('coalesces concurrent refreshes for a rotating token', () async {
      final response = Completer<http.Response>();
      var requests = 0;
      final session =
          _session(_tokenExpiringAt(_now.add(const Duration(seconds: 30))));
      final store = _MemorySessionStore(session);
      final client = MockClient((_) {
        requests++;
        return response.future;
      });
      final firstRefresher = AuthSessionRefresher(
        sessionStore: store,
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
        clock: () => _now,
      );
      final secondRefresher = AuthSessionRefresher(
        sessionStore: store,
        client: client,
        baseUrl: Uri.parse('https://api.example.test/api'),
        clock: () => _now,
      );

      final first = firstRefresher.refreshIfNeeded(session);
      final second = secondRefresher.refreshIfNeeded(session);
      response.complete(
        http.Response(
          jsonEncode(_sessionJson(
            accessToken: 'new-access-token',
            refreshToken: 'new-refresh-token',
          )),
          200,
        ),
      );

      expect(await first, await second);
      expect(requests, 1);
    });

    test('clears the session when the refresh token is rejected', () async {
      final session =
          _session(_tokenExpiringAt(_now.add(const Duration(seconds: 30))));
      final store = _MemorySessionStore(session);
      final refresher = AuthSessionRefresher(
        sessionStore: store,
        client: MockClient((_) async => http.Response(
              jsonEncode({'message': 'Invalid or expired refresh token'}),
              401,
            )),
        baseUrl: Uri.parse('https://api.example.test/api'),
        clock: () => _now,
      );

      await expectLater(
        refresher.refreshIfNeeded(session),
        throwsA(
          isA<AuthException>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
      expect(store.wasCleared, isTrue);
    });
  });
}

final _now = DateTime.utc(2026, 12, 6, 0, 0);

AuthSession _session(String accessToken) => AuthSession(
      accessToken: accessToken,
      refreshToken: 'old-refresh-token',
      profile: const AuthProfile(
        key: 'resident:unit-1',
        role: 'RESIDENT',
        label: 'A-101',
        sublabel: 'Resident',
        societyId: 'society-1',
        unitId: 'unit-1',
      ),
      requiresPasswordChange: false,
    );

String _tokenExpiringAt(DateTime time) {
  String encode(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${encode({'alg': 'none', 'typ': 'JWT'})}.'
      '${encode({'exp': time.millisecondsSinceEpoch / 1000})}.signature';
}

Map<String, Object?> _sessionJson({
  required String accessToken,
  required String refreshToken,
}) =>
    {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'profile': {
        'key': 'resident:unit-1',
        'role': 'RESIDENT',
        'label': 'A-101',
        'sublabel': 'Resident',
        'societyId': 'society-1',
        'unitId': 'unit-1',
      },
      'requiresPasswordChange': false,
    };

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

  AuthSession? session;
  AuthSession? savedSession;
  bool wasCleared = false;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> save(AuthSession value) async {
    session = value;
    savedSession = value;
  }

  @override
  Future<void> clear() async {
    session = null;
    wasCleared = true;
  }
}
