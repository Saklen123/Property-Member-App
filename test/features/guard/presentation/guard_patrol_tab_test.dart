import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jinanam_property_member/features/auth/data/auth_models.dart';
import 'package:jinanam_property_member/features/auth/data/auth_session_store.dart';
import 'package:jinanam_property_member/features/guard/data/guard_repository.dart';
import 'package:jinanam_property_member/features/guard/presentation/widgets/guard_patrol_tab.dart';

const _checkpointId = '11111111-1111-4111-8111-111111111111';

void main() {
  test('loads checkpoints and recent scans and records a patrol QR scan',
      () async {
    http.Request? scanRequest;
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gatekeeper/patrol-checkpoints':
          return http.Response(
            jsonEncode([
              {
                'id': _checkpointId,
                'name': 'Lobby',
                'isActive': true,
              },
            ]),
            200,
          );
        case '/api/gatekeeper/patrol/scans/recent':
          return http.Response(jsonEncode([_recentScan()]), 200);
        case '/api/gatekeeper/patrol/scan':
          scanRequest = request;
          return http.Response(
            jsonEncode({
              'scannedAt': '2026-12-28T01:02:03.000Z',
            }),
            201,
          );
        default:
          fail('Unexpected request ${request.url}');
      }
    });
    final repository = _repository(client);
    addTearDown(() {
      repository.close();
      client.close();
    });

    final checkpoints = await repository.loadPatrolCheckpoints();
    final recentScans = await repository.loadRecentPatrolScans();
    final scannedAt = await repository.recordPatrolScan(
      checkpointId: _checkpointId,
      scanLatitude: 19.076,
      scanLongitude: 72.8777,
    );

    expect(checkpoints.single.name, 'Lobby');
    expect(recentScans.single.guardName, 'Ravi Kumar');
    expect(scannedAt, '2026-12-28T01:02:03.000Z');
    expect(scanRequest?.method, 'POST');
    expect(jsonDecode(scanRequest!.body), {
      'checkpointId': _checkpointId,
      'scanLatitude': 19.076,
      'scanLongitude': 72.8777,
    });
  });

  testWidgets('shows the recent patrol activity for the guard', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/gatekeeper/patrol-checkpoints') {
        return http.Response(
          jsonEncode([
            {'id': _checkpointId, 'name': 'Lobby', 'isActive': true},
          ]),
          200,
        );
      }
      if (request.url.path == '/api/gatekeeper/patrol/scans/recent') {
        return http.Response(jsonEncode([_recentScan()]), 200);
      }
      fail('Unexpected request ${request.url}');
    });
    final repository = _repository(client);
    addTearDown(() {
      repository.close();
      client.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GuardPatrolTab(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Guard Patrolling'), findsOneWidget);
    expect(find.text('1 active checkpoint'), findsOneWidget);
    expect(find.text('Lobby'), findsOneWidget);
    expect(find.text('Guard: Ravi Kumar'), findsOneWidget);
  });
}

Map<String, Object?> _recentScan() => {
      'id': '22222222-2222-4222-8222-222222222222',
      'guardName': 'Ravi Kumar',
      'checkpointId': _checkpointId,
      'checkpointName': 'Lobby',
      'scannedAt': '2026-12-28T01:02:03.000Z',
      'locationMismatch': false,
    };

GuardRepository _repository(http.Client client) => GuardRepository(
      sessionStore: _MemoryAuthStore(),
      shiftStore: _MemoryShiftStore(),
      client: client,
      baseUrl: Uri.parse('https://api.example.test/api'),
    )..setShiftRequired(false);

class _MemoryAuthStore implements AuthSessionStore {
  @override
  Future<void> clear() async {}

  @override
  Future<AuthSession?> read() async => const AuthSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        profile: AuthProfile(
          key: 'guard-profile',
          role: 'GUARD',
          label: 'Green Residency',
          sublabel: 'Security Guard',
        ),
        requiresPasswordChange: false,
      );

  @override
  Future<void> save(AuthSession session) async {}
}

class _MemoryShiftStore implements GuardShiftStore {
  @override
  Future<void> clear() async {}

  @override
  Future<GuardShiftSession?> read() async => null;

  @override
  Future<void> save(GuardShiftSession session) async {}

  @override
  Future<void> setGateId(String gateId) async {}
}
